import { Router } from 'express';
import { one, many, query } from '../db.js';
import { requireAuth, optionalAuth, publicUser } from '../middleware/auth.js';
import { asyncHandler, notify, awardPoints, slugify, ticketCode, pagination } from '../utils/helpers.js';

const router = Router();

function mapEvent(row) {
  if (!row) return null;
  return {
    id: row.id,
    kind: row.kind,
    title: row.title,
    slug: row.slug,
    description: row.description,
    coverUrl: row.cover_url,
    category: row.category,
    startsAt: row.starts_at,
    endsAt: row.ends_at,
    venueName: row.venue_name,
    address: row.address,
    city: row.city,
    lat: row.lat,
    lng: row.lng,
    isPaid: row.is_paid,
    price: Number(row.price || 0),
    currency: row.currency,
    capacity: row.capacity,
    visibility: row.visibility,
    requiresApproval: row.requires_approval,
    status: row.status,
    isFeatured: row.is_featured,
    ticketCode: row.ticket_code || null,
    checkedInAt: row.checked_in_at || null,
    attendeeCount: row.attendee_count || 0,
    interestedCount: row.interested_count || 0,
    rating: row.rating ? Number(row.rating) : null,
    reviewCount: row.review_count || 0,
    myStatus: row.my_status || null,
    organizer: row.organizer_id
      ? {
          id: row.organizer_id,
          username: row.organizer_username,
          fullName: row.organizer_name,
          avatarUrl: row.organizer_avatar,
          isVerified: row.organizer_verified,
        }
      : null,
    createdAt: row.created_at,
  };
}

const EVENT_SELECT = `
  e.*,
  (SELECT count(*) FROM event_registrations r WHERE r.event_id = e.id AND r.status = 'attending')::int AS attendee_count,
  (SELECT count(*) FROM event_registrations r WHERE r.event_id = e.id AND r.status = 'interested')::int AS interested_count,
  (SELECT round(avg(rating)::numeric, 1) FROM reviews r WHERE r.event_id = e.id) AS rating,
  (SELECT count(*) FROM reviews r WHERE r.event_id = e.id)::int AS review_count,
  u.username AS organizer_username, u.full_name AS organizer_name,
  u.avatar_url AS organizer_avatar, u.is_verified AS organizer_verified,
  vr.status AS my_status, vr.ticket_code, vr.checked_in_at
  FROM events e JOIN users u ON u.id = e.organizer_id
  LEFT JOIN event_registrations vr ON vr.event_id = e.id AND vr.user_id = $1`;

router.get('/', optionalAuth, asyncHandler(async (req, res) => {
  const { limit, offset } = pagination(req);
  const params = [req.user?.id || null];
  const clauses = [`e.status IN ('published','completed')`];

  if (req.query.kind) { params.push(req.query.kind); clauses.push(`e.kind = $${params.length}`); }
  if (req.query.category) { params.push(req.query.category); clauses.push(`e.category = $${params.length}`); }
  if (req.query.city) { params.push(`%${req.query.city}%`); clauses.push(`e.city ILIKE $${params.length}`); }
  if (req.query.q) { params.push(`%${req.query.q}%`); clauses.push(`(e.title ILIKE $${params.length} OR e.description ILIKE $${params.length})`); }
  if (req.query.featured === 'true') clauses.push('e.is_featured = true');
  if (req.query.paid === 'true') clauses.push('e.is_paid = true');
  if (req.query.organizer) { params.push(req.query.organizer); clauses.push(`e.organizer_id = $${params.length}`); }
  if (req.query.when === 'today') clauses.push(`e.starts_at::date = current_date`);
  if (req.query.when === 'week') clauses.push(`e.starts_at BETWEEN now() AND now() + interval '7 days'`);
  if (req.query.when === 'upcoming') clauses.push('e.starts_at >= now()');

  params.push(limit, offset);
  const rows = await many(
    `SELECT ${EVENT_SELECT}
     WHERE ${clauses.join(' AND ')}
     ORDER BY e.is_featured DESC, e.starts_at ASC
     LIMIT $${params.length - 1} OFFSET $${params.length}`,
    params
  );
  res.json({ events: rows.map(mapEvent) });
}));

router.get('/my', requireAuth, asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT ${EVENT_SELECT}
     WHERE vr.status IN ('attending','interested','pending')
     ORDER BY e.starts_at DESC`,
    [req.user.id]
  );
  res.json({ events: rows.map((r) => ({ ...mapEvent(r), ticketCode: r.ticket_code, checkedInAt: r.checked_in_at })) });
}));

router.get('/created', requireAuth, asyncHandler(async (req, res) => {
  const rows = await many(
    `SELECT ${EVENT_SELECT}
     WHERE e.organizer_id = $2 ORDER BY e.created_at DESC`,
    [req.user.id, req.user.id]
  );
  res.json({ events: rows.map(mapEvent) });
}));

router.get('/:id', optionalAuth, asyncHandler(async (req, res) => {
  const row = await one(
    `SELECT ${EVENT_SELECT} WHERE e.id = $2`,
    [req.user?.id || null, req.params.id]
  );
  if (!row) return res.status(404).json({ error: 'Event not found' });

  const [tickets, attendees, reviews, announcements] = await Promise.all([
    many('SELECT * FROM ticket_types WHERE event_id = $1 ORDER BY price ASC', [req.params.id]),
    many(
      `SELECT u.id, u.username, u.full_name, u.avatar_url, r.status
       FROM event_registrations r JOIN users u ON u.id = r.user_id
       WHERE r.event_id = $1 AND r.status IN ('attending','interested') LIMIT 100`,
      [req.params.id]
    ),
    many(
      `SELECT r.*, u.username, u.full_name, u.avatar_url
       FROM reviews r JOIN users u ON u.id = r.user_id
       WHERE r.event_id = $1 ORDER BY r.created_at DESC LIMIT 50`,
      [req.params.id]
    ),
    many(
      `SELECT n.id, n.body, n.created_at, u.username, u.avatar_url
       FROM notifications n LEFT JOIN users u ON u.id = n.actor_id
       WHERE n.entity_type = 'event' AND n.entity_id = $1 AND n.type = 'announcement'
       ORDER BY n.created_at DESC LIMIT 20`,
      [req.params.id]
    ),
  ]);

  let conversationId = null;
  if (req.user) {
    const convo = await one(
      `SELECT c.id FROM conversations c JOIN conversation_members m ON m.conversation_id = c.id
       WHERE c.type = 'event' AND c.event_id = $1 AND m.user_id = $2`,
      [req.params.id, req.user.id]
    );
    conversationId = convo?.id || null;
  }

  res.json({
    event: mapEvent(row),
    ticketTypes: tickets.map((t) => ({ id: t.id, name: t.name, price: Number(t.price), quantity: t.quantity, sold: t.sold })),
    attendees: attendees.map((a) => ({ ...publicUser(a), status: a.status })),
    reviews: reviews.map((r) => ({
      id: r.id, rating: r.rating, body: r.body, photos: r.photos, isVerified: r.is_verified, createdAt: r.created_at,
      author: { id: r.user_id, username: r.username, fullName: r.full_name, avatarUrl: r.avatar_url },
    })),
    announcements: announcements.map((a) => ({ id: a.id, body: a.body, createdAt: a.created_at, author: a.username })),
    conversationId,
  });
}));

router.post('/', requireAuth, asyncHandler(async (req, res) => {
  const {
    kind = 'event', title, description = '', coverUrl = null, category = 'social',
    startsAt, endsAt = null, venueName = null, address = null, city = null,
    lat = null, lng = null, isPaid = false, price = 0, currency = 'ETB',
    capacity = null, visibility = 'public', requiresApproval = false, status = 'published',
  } = req.body || {};

  if (!title || !startsAt) return res.status(400).json({ error: 'Title and start time are required' });
  if (!['event', 'meetup'].includes(kind)) return res.status(400).json({ error: 'Invalid kind' });

  const row = await one(
    `INSERT INTO events (organizer_id, kind, title, slug, description, cover_url, category, starts_at, ends_at,
       venue_name, address, city, lat, lng, is_paid, price, currency, capacity, visibility, requires_approval, status)
     VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16,$17,$18,$19,$20,$21) RETURNING *`,
    [req.user.id, kind, title, slugify(title), description, coverUrl, category, startsAt, endsAt,
     venueName, address, city, lat, lng, isPaid, price, currency, capacity, visibility, requiresApproval, status]
  );

  if (kind === 'event') {
    const convo = await one(
      `INSERT INTO conversations (type, title, event_id, created_by) VALUES ('event', $1, $2, $3) RETURNING id`,
      [`${title} — event chat`, row.id, req.user.id]
    );
    await query(
      `INSERT INTO conversation_members (conversation_id, user_id, role) VALUES ($1, $2, 'admin')`,
      [convo.id, req.user.id]
    );
  }

  await awardPoints(req.user.id, 10, `${kind}.created`);
  res.status(201).json({ event: mapEvent({ ...row, organizer_id: req.user.id, organizer_username: req.user.username, organizer_name: req.user.full_name, organizer_avatar: req.user.avatar_url, organizer_verified: req.user.is_verified }) });
}));

router.patch('/:id', requireAuth, asyncHandler(async (req, res) => {
  const event = await one('SELECT * FROM events WHERE id = $1', [req.params.id]);
  if (!event) return res.status(404).json({ error: 'Event not found' });
  if (event.organizer_id !== req.user.id && req.user.platform_role === 'user') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  const map = {
    title: 'title', description: 'description', coverUrl: 'cover_url', category: 'category',
    startsAt: 'starts_at', endsAt: 'ends_at', venueName: 'venue_name', address: 'address',
    city: 'city', lat: 'lat', lng: 'lng', isPaid: 'is_paid', price: 'price',
    capacity: 'capacity', visibility: 'visibility', requiresApproval: 'requires_approval',
    status: 'status', isFeatured: 'is_featured',
  };
  const sets = [];
  const values = [req.params.id];
  for (const [key, column] of Object.entries(map)) {
    if (req.body?.[key] !== undefined) { values.push(req.body[key]); sets.push(`${column} = $${values.length}`); }
  }
  if (!sets.length) return res.json({ ok: true });
  const updated = await one(`UPDATE events SET ${sets.join(', ')} WHERE id = $1 RETURNING *`, values);

  if (updated.status === 'cancelled') {
    await query(
      `INSERT INTO notifications (user_id, actor_id, type, entity_type, entity_id, body)
       SELECT user_id, $1, 'event_cancelled', 'event', $2, $3
       FROM event_registrations WHERE event_id = $2 AND status IN ('attending','pending','interested')`,
      [req.user.id, updated.id, `Event cancelled: ${updated.title}`]
    );
  }
  if (updated.status === 'published' && event.status !== 'published') {
    await query(
      `INSERT INTO notifications (user_id, actor_id, type, entity_type, entity_id, body)
       SELECT follower_id, $1, 'event_new', 'event', $2, $3 FROM follows WHERE following_id = $1`,
      [req.user.id, updated.id, `New event from ${req.user.full_name}: ${updated.title}`]
    );
  }
  res.json({ event: mapEvent(updated) });
}));

router.delete('/:id', requireAuth, asyncHandler(async (req, res) => {
  const event = await one('SELECT organizer_id FROM events WHERE id = $1', [req.params.id]);
  if (!event) return res.status(404).json({ error: 'Event not found' });
  if (event.organizer_id !== req.user.id && req.user.platform_role === 'user') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  await query('DELETE FROM events WHERE id = $1', [req.params.id]);
  res.json({ ok: true });
}));

router.post('/:id/tickets', requireAuth, asyncHandler(async (req, res) => {
  const event = await one('SELECT organizer_id, is_paid FROM events WHERE id = $1', [req.params.id]);
  if (!event) return res.status(404).json({ error: 'Event not found' });
  if (event.organizer_id !== req.user.id && req.user.platform_role === 'user') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  const tiers = Array.isArray(req.body?.ticketTypes) ? req.body.ticketTypes : [];
  const created = [];
  for (const tier of tiers) {
    if (!tier.name) continue;
    const row = await one(
      `INSERT INTO ticket_types (event_id, name, price, quantity) VALUES ($1, $2, $3, $4) RETURNING *`,
      [req.params.id, tier.name, Number(tier.price || 0), Number(tier.quantity || 50)]
    );
    created.push(row);
  }
  res.status(201).json({ ticketTypes: created });
}));

router.post('/:id/register', requireAuth, asyncHandler(async (req, res) => {
  const event = await one('SELECT * FROM events WHERE id = $1', [req.params.id]);
  if (!event) return res.status(404).json({ error: 'Event not found' });
  if (event.status !== 'published') return res.status(400).json({ error: 'Event is not open for registration' });

  const requested = String(req.body?.status || 'attending');
  if (!['interested', 'attending'].includes(requested)) {
    return res.status(400).json({ error: 'Status must be interested or attending' });
  }

  let status = requested;
  if (requested === 'attending' && event.requires_approval) status = 'pending';
  if (requested === 'attending' && event.capacity) {
    const count = await one(
      `SELECT count(*)::int AS c FROM event_registrations WHERE event_id = $1 AND status IN ('attending','pending')`,
      [event.id]
    );
    if (count.c >= event.capacity) status = 'waitlisted';
  }

  const ticketTypeId = req.body?.ticketTypeId || null;
  const code = status === 'attending' ? ticketCode() : null;
  const registration = await one(
    `INSERT INTO event_registrations (event_id, user_id, status, ticket_code, ticket_type_id)
     VALUES ($1, $2, $3, $4, $5)
     ON CONFLICT (event_id, user_id) DO UPDATE
       SET status = EXCLUDED.status, ticket_code = COALESCE(EXCLUDED.ticket_code, event_registrations.ticket_code)
     RETURNING *`,
    [event.id, req.user.id, status, code, ticketTypeId]
  );

  if (status === 'attending') {
    await query(
      `INSERT INTO conversation_members (conversation_id, user_id)
       SELECT id, $1 FROM conversations WHERE type = 'event' AND event_id = $2
       ON CONFLICT DO NOTHING`,
      [req.user.id, event.id]
    );
    await notify(event.organizer_id, req.user.id, 'event_registration', `${req.user.full_name} joined ${event.title}`, 'event', event.id);
    await awardPoints(req.user.id, 5, 'event.joined');
  }
  if (status === 'pending') {
    await notify(event.organizer_id, req.user.id, 'event_request', `${req.user.full_name} requested to join ${event.title}`, 'event', event.id);
  }

  res.status(201).json({
    registration: {
      id: registration.id, status: registration.status, ticketCode: registration.ticket_code,
      checkedInAt: registration.checked_in_at,
    },
  });
}));

router.delete('/:id/register', requireAuth, asyncHandler(async (req, res) => {
  const registration = await one(
    `UPDATE event_registrations SET status = 'cancelled'
     WHERE event_id = $1 AND user_id = $2 RETURNING *`,
    [req.params.id, req.user.id]
  );
  if (!registration) return res.status(404).json({ error: 'Registration not found' });

  const waitlisted = await one(
    `SELECT * FROM event_registrations WHERE event_id = $1 AND status = 'waitlisted'
     ORDER BY created_at ASC LIMIT 1`,
    [req.params.id]
  );
  if (waitlisted) {
    await query(
      `UPDATE event_registrations SET status = 'attending', ticket_code = $2 WHERE id = $1`,
      [waitlisted.id, ticketCode()]
    );
    await notify(waitlisted.user_id, null, 'event_waitlist', 'A place opened up and you are now attending', 'event', req.params.id);
  }
  res.json({ ok: true });
}));

router.get('/:id/registrations', requireAuth, asyncHandler(async (req, res) => {
  const event = await one('SELECT organizer_id FROM events WHERE id = $1', [req.params.id]);
  if (!event) return res.status(404).json({ error: 'Event not found' });
  if (event.organizer_id !== req.user.id && req.user.platform_role === 'user') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  const rows = await many(
    `SELECT r.*, u.username, u.full_name, u.avatar_url
     FROM event_registrations r JOIN users u ON u.id = r.user_id
     WHERE r.event_id = $1 ORDER BY r.created_at DESC`,
    [req.params.id]
  );
  res.json({
    registrations: rows.map((r) => ({
      id: r.id, status: r.status, ticketCode: r.ticket_code, checkedInAt: r.checked_in_at,
      createdAt: r.created_at, user: { ...publicUser(r), fullName: r.full_name, avatarUrl: r.avatar_url },
    })),
  });
}));

router.post('/:id/registrations/:registrationId/:action', requireAuth, asyncHandler(async (req, res) => {
  const event = await one('SELECT organizer_id, title FROM events WHERE id = $1', [req.params.id]);
  if (!event) return res.status(404).json({ error: 'Event not found' });
  if (event.organizer_id !== req.user.id && req.user.platform_role === 'user') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  const action = req.params.action;
  if (!['approve', 'reject'].includes(action)) return res.status(400).json({ error: 'Invalid action' });

  const status = action === 'approve' ? 'attending' : 'declined';
  const registration = await one(
    `UPDATE event_registrations SET status = $3, ticket_code = CASE WHEN $3 = 'attending' THEN COALESCE(ticket_code, $4) ELSE ticket_code END
     WHERE id = $1 AND event_id = $2 RETURNING *`,
    [req.params.registrationId, req.params.id, status, ticketCode()]
  );
  if (!registration) return res.status(404).json({ error: 'Registration not found' });

  if (status === 'attending') {
    await query(
      `INSERT INTO conversation_members (conversation_id, user_id)
       SELECT id, $1 FROM conversations WHERE type = 'event' AND event_id = $2
       ON CONFLICT DO NOTHING`,
      [registration.user_id, req.params.id]
    );
  }
  await notify(registration.user_id, req.user.id,
    action === 'approve' ? 'event_approved' : 'event_declined',
    action === 'approve' ? `Your spot at ${event.title} is confirmed` : `Your request for ${event.title} was declined`,
    'event', event.id);
  res.json({ registration });
}));

router.post('/:id/checkin', requireAuth, asyncHandler(async (req, res) => {
  const event = await one('SELECT organizer_id, title FROM events WHERE id = $1', [req.params.id]);
  if (!event) return res.status(404).json({ error: 'Event not found' });
  if (event.organizer_id !== req.user.id && req.user.platform_role === 'user') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  const registration = await one(
    `UPDATE event_registrations SET checked_in_at = now()
     WHERE event_id = $1 AND ticket_code = $2 AND status = 'attending' AND checked_in_at IS NULL
     RETURNING *`,
    [req.params.id, String(req.body?.ticketCode || '').trim()]
  );
  if (!registration) return res.status(404).json({ error: 'Ticket not valid or already checked in' });
  await awardPoints(registration.user_id, 15, 'event.attended');
  res.json({ checkedIn: true, userId: registration.user_id });
}));

router.post('/:id/announce', requireAuth, asyncHandler(async (req, res) => {
  const event = await one('SELECT organizer_id, title FROM events WHERE id = $1', [req.params.id]);
  if (!event) return res.status(404).json({ error: 'Event not found' });
  if (event.organizer_id !== req.user.id && req.user.platform_role === 'user') {
    return res.status(403).json({ error: 'Not allowed' });
  }
  const body = String(req.body?.body || '').trim();
  if (!body) return res.status(400).json({ error: 'Message is empty' });
  await query(
    `INSERT INTO notifications (user_id, actor_id, type, entity_type, entity_id, body)
     SELECT user_id, $1, 'announcement', 'event', $2, $3
     FROM event_registrations WHERE event_id = $2 AND status IN ('attending','interested','pending')`,
    [req.user.id, event.id, body]
  );
  res.status(201).json({ sent: true });
}));

router.post('/:id/discussion', requireAuth, asyncHandler(async (req, res) => {
  let convo = await one(`SELECT * FROM conversations WHERE type = 'event' AND event_id = $1`, [req.params.id]);
  if (!convo) {
    convo = await one(
      `INSERT INTO conversations (type, title, event_id, created_by) VALUES ('event', 'Event discussion', $1, $2) RETURNING *`,
      [req.params.id, req.user.id]
    );
  }
  await query(
    `INSERT INTO conversation_members (conversation_id, user_id) VALUES ($1, $2) ON CONFLICT DO NOTHING`,
    [convo.id, req.user.id]
  );
  res.json({ conversationId: convo.id });
}));

export default router;
