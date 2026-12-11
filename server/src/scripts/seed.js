import bcrypt from 'bcryptjs';
import { pool, one, query } from '../db.js';
import { runSchema } from './setup.js';
import 'dotenv/config';

const img = (id, w = 1000) => `https://images.unsplash.com/photo-${id}?auto=format&fit=crop&w=${w}&q=80`;
const at = (days, hours = 18) => {
  const d = new Date();
  d.setDate(d.getDate() + days);
  d.setHours(hours, 0, 0, 0);
  return d.toISOString();
};

const PEOPLE = [
  {
    username: 'admin', fullName: 'EthioHub Admin', email: 'admin@ethiohub.app',
    password: 'Admin1234', role: 'admin', accountType: 'professional', verified: true,
    bio: 'Platform administration account.', location: 'Addis Ababa', profession: 'Platform Team',
    avatar: img('1531427186611-ecfd6d936c79', 300), interests: ['technology', 'community'],
  },
  {
    username: 'hanna.events', fullName: 'Hanna Tesfaye', email: 'hanna@ethiohub.app',
    password: 'Password123', accountType: 'organizer', verified: true,
    bio: 'Event organizer. Live music, networking nights and city meetups in Addis Ababa.',
    location: 'Addis Ababa', profession: 'Event Producer',
    avatar: img('1494790108377-be9c29b29330', 300), interests: ['music', 'networking', 'coffee'],
  },
  {
    username: 'dawit.dev', fullName: 'Dawit Bekele', email: 'dawit@ethiohub.app',
    password: 'Password123', accountType: 'professional', verified: true,
    bio: 'Software engineer. Flutter and Node.js. I organise the Addis Tech Community.',
    location: 'Addis Ababa', profession: 'Software Engineer',
    avatar: img('1500648767791-00dcc994a43e', 300), interests: ['technology', 'startups', 'hiking'],
  },
  {
    username: 'selam', fullName: 'Selam Girma', email: 'selam@ethiohub.app',
    password: 'Password123', accountType: 'personal', verified: false,
    bio: 'Photographer and traveller. Coffee first, then the world.',
    location: 'Addis Ababa', profession: 'Photographer',
    avatar: img('1534528741775-53994a69daeb', 300), interests: ['photography', 'travel', 'coffee'],
  },
  {
    username: 'merkato', fullName: 'Merkato Coffee House', email: 'hello@merkato.coffee',
    password: 'Password123', accountType: 'business', verified: true,
    bio: 'Specialty coffee, pastries and evening acoustic sessions in Bole.',
    location: 'Bole, Addis Ababa', profession: 'Coffee House',
    avatar: img('1501339847302-ac426a4a7cbb', 300), interests: ['coffee', 'food', 'music'],
  },
  {
    username: 'abebe', fullName: 'Abebe Kebede', email: 'abebe@ethiohub.app',
    password: 'Password123', accountType: 'personal', verified: false,
    bio: 'Runner, hiker and amateur chef. Looking for weekend adventures.',
    location: 'Addis Ababa', profession: 'Project Manager',
    avatar: img('1507003211169-0a1dd7228f2d', 300), interests: ['sports', 'hiking', 'food'],
  },
  {
    username: 'techclub', fullName: 'Addis Tech Community', email: 'club@addistech.dev',
    password: 'Password123', accountType: 'community', verified: true,
    bio: 'A community of developers, designers and founders in Addis Ababa.',
    location: 'Addis Ababa', profession: 'Tech Community',
    avatar: img('1519389950473-47ba0277781c', 300), interests: ['technology', 'startups'],
  },
];

const POSTS = [
  { author: 'hanna.events', body: 'Timkat is near. Sunset rehearsal with the choir on Friday 🌅 Live band and buna after. #addislife #timkat', media: [img('1501386761578-eac5c94b800a')], location: 'Entoto Park, Addis Ababa' },
  { author: 'selam', body: 'Morning light over the Blue Nile. Bahir Dar, you are beautiful. #photography #ethiopia', media: [img('1501785888041-af3ef285b470')], location: 'Bahir Dar' },
  { author: 'dawit.dev', body: 'Mekelle build night was full. 80 builders, 4 talks, endless coffee ☕️ Thank you all. #flutter #tech', media: [img('1517048676732-d65bc937f952')], location: 'Mekelle' },
  { author: 'merkato', body: 'New single-origin Yirgacheffe is on the bar today. Come taste it before the evening acoustic set. #coffee', media: [img('1509042239860-f550ce710b93')], location: 'Merkato Coffee House, Bole' },
  { author: 'abebe', body: 'Sunday trail run at the Bishoftu crater lakes, 12km, easy pace. Who joins? #running #meetup', media: [img('1551632811-561732d1e306')], location: 'Bishoftu' },
  { author: 'hanna.events', body: 'Rooftop networking night in Bole — founders, designers and investors. Applications close Thursday. #networking', media: [img('1528605248644-14dd04022da1')], location: 'Bole, Addis Ababa' },
  { author: 'selam', body: 'Injera, tibs and one long table in Harar. Best kind of Saturday. #social #food', media: [img('1504674900247-0877df9cc836'), img('1517248135467-4c7edcad34c4')], location: 'Harar Jugol' },
  { author: 'merkato', body: 'Buna ceremony this Saturday. Three rounds, popcorn and many stories. Come early. #coffee #culture', media: [], location: 'Merkato Coffee House, Bole' },
  { author: 'dawit.dev', body: 'New members from Hawassa and Jimma joined the community this week. Say hello 👋 #community', media: [], location: null },
  { author: 'techclub', body: 'Community poll: should the next workshop cover Flutter animations or Node.js performance? Comment below 👇 #community', media: [], location: null },
];

const EVENTS = [
  {
    organizer: 'hanna.events', kind: 'event', title: 'Sunset Acoustic Night',
    description: 'An open-air acoustic session with local artists, coffee and street food. Bring a friend. Gates open at 17:00.',
    cover: img('1501386761578-eac5c94b800a'), category: 'music', days: 3,
    venue: 'Entoto Park Amphitheatre', address: 'Entoto Park, Gulele', city: 'Addis Ababa',
    lat: 9.0865, lng: 38.7636, paid: true, price: 500, capacity: 120, featured: true,
  },
  {
    organizer: 'techclub', kind: 'event', title: 'Flutter Builders Meetup',
    description: 'Four short talks on Flutter architecture, offline storage and design systems. Open to all levels.',
    cover: img('1517048676732-d65bc937f952'), category: 'technology', days: 6,
    venue: 'Sarit Expo Centre', address: 'Ring Road, Wello Sefer', city: 'Addis Ababa',
    lat: 8.9973, lng: 38.7709, paid: false, price: 0, capacity: 150, featured: true,
  },
  {
    organizer: 'merkato', kind: 'event', title: 'Coffee Cupping Workshop',
    description: 'Taste and score Yirgacheffe, Harar and Sidamo beans with our head roaster. All materials included.',
    cover: img('1509042239860-f550ce710b93'), category: 'food', days: 9,
    venue: 'Merkato Coffee House', address: 'Cameroon Street, Bole', city: 'Addis Ababa',
    lat: 9.0106, lng: 38.7866, paid: true, price: 350, capacity: 25, featured: false,
  },
  {
    organizer: 'hanna.events', kind: 'event', title: 'Founders Rooftop Networking',
    description: 'Structured networking for founders, operators and investors. Drinks included. Approval required.',
    cover: img('1528605248644-14dd04022da1'), category: 'business', days: 12,
    venue: 'Skylight Hotel Rooftop', address: 'Africa Avenue, Bole', city: 'Addis Ababa',
    lat: 9.0127, lng: 38.7901, paid: true, price: 1200, capacity: 60, approval: true, featured: false,
  },
  {
    organizer: 'abebe', kind: 'meetup', title: 'Blue Nile Trail Run',
    description: 'Easy 12km run along the Blue Nile with buna at the end. Meet at the old bridge at 06:30.',
    cover: img('1551632811-561732d1e306'), category: 'sports', days: 4, hours: 7,
    venue: 'Blue Nile Bridge', address: 'Abay River', city: 'Bahir Dar',
    lat: 11.5936, lng: 37.3908, paid: false, price: 0, capacity: 15,
  },
  {
    organizer: 'selam', kind: 'meetup', title: 'Golden Hour Photography Walk',
    description: 'A casual photo walk inside the old walled city. Phones and cameras welcome. 6 spots left.',
    cover: img('1501785888041-af3ef285b470'), category: 'photography', days: 7, hours: 16,
    venue: 'Jugol Wall', address: 'Old Town', city: 'Harar',
    lat: 9.3117, lng: 42.1181, paid: false, price: 0, capacity: 12,
  },
  {
    organizer: 'merkato', kind: 'meetup', title: 'Language Exchange Evening',
    description: 'Practice Amharic, Sidama, English and French over buna and pastries. Beginners are welcome.',
    cover: img('1529156069898-49953e39b3ac'), category: 'social', days: 10, hours: 18,
    venue: 'Lake Hawassa Promenade', address: 'Lakefront', city: 'Hawassa',
    lat: 7.0433, lng: 38.4830, paid: false, price: 0, capacity: 30,
  },
  {
    organizer: 'techclub', kind: 'meetup', title: 'Startup Founders Breakfast',
    description: 'Monthly breakfast for early-stage founders from Adama, Bishoftu and Addis. Invite-only room after registration.',
    cover: img('1521737604893-d14cc237f11d'), category: 'business', days: 14, hours: 8,
    venue: 'Adama Business Center', address: 'Franko Area', city: 'Adama',
    lat: 8.5410, lng: 39.2689, paid: false, price: 0, capacity: 20,
  },
];

const COMMUNITIES = [
  { owner: 'techclub', name: 'Addis Tech Community', description: 'Developers, designers and founders building across Ethiopia. Weekly meetups and workshops.', category: 'technology', cover: img('1556761175-b413da4baf72') },
  { owner: 'selam', name: 'Ethiopian Photographers', description: 'Share work and join photo walks from Entoto to Harar. All formats welcome.', category: 'photography', cover: img('1501785888041-af3ef285b470') },
  { owner: 'abebe', name: 'Ethiopian Trail & Adventure', description: 'Weekend hikes and runs in the Rift Valley, Bale and the Simien Mountains.', category: 'sports', cover: img('1551632811-561732d1e306') },
  { owner: 'merkato', name: 'Buna Culture', description: 'Yirgacheffe, Harar and Sidamo beans. Cupping, brewing and bean talk.', category: 'food', cover: img('1501339847302-ac426a4a7cbb') },
];

async function main() {
  await runSchema();
  console.log('[seed] schema reset');

  const ids = {};
  for (const person of PEOPLE) {
    const hash = await bcrypt.hash(person.password, 10);
    const row = await one(
      `INSERT INTO users (username, full_name, email, password_hash, account_type, platform_role, bio, avatar_url,
         cover_url, location, profession, interests, is_verified)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13) RETURNING id`,
      [person.username, person.fullName, person.email, hash, person.accountType, person.role || 'user',
       person.bio, person.avatar, img('1519681393784-d120267933ba'), person.location, person.profession,
       person.interests, person.verified]
    );
    ids[person.username] = row.id;
  }

  // Follows
  const follows = [
    ['selam', 'hanna.events'], ['selam', 'dawit.dev'], ['selam', 'merkato'], ['selam', 'abebe'],
    ['dawit.dev', 'hanna.events'], ['dawit.dev', 'techclub'], ['abebe', 'selam'], ['abebe', 'hanna.events'],
    ['hanna.events', 'selam'], ['hanna.events', 'merkato'], ['merkato', 'hanna.events'], ['merkato', 'selam'],
  ];
  for (const [a, b] of follows) {
    await query('INSERT INTO follows (follower_id, following_id) VALUES ($1,$2) ON CONFLICT DO NOTHING', [ids[a], ids[b]]);
  }

  // Posts
  let offset = 0;
  for (const post of POSTS) {
    offset += 1;
    const hashtags = [...String(post.body).matchAll(/#([\p{L}\p{N}_]+)/gu)].map((m) => m[1].toLowerCase());
    const row = await one(
      `INSERT INTO posts (author_id, body, media, location, hashtags, created_at)
       VALUES ($1,$2,$3,$4,$5, now() - ($6 || ' hours')::interval) RETURNING id`,
      [ids[post.author], post.body, JSON.stringify(post.media.map((url) => ({ url, type: 'image' }))),
       post.location, hashtags, offset * 5]
    );
    if (post.author === 'techclub') {
      await query('INSERT INTO posts (author_id, body, created_at) VALUES ($1, $2, now() - interval \'2 hours\')',
        [ids[post.author], 'Reminder: our community guidelines apply in all threads. Be kind.']);
    }
    // likes
    for (const liker of Object.keys(ids)) {
      if (liker !== post.author && Math.random() > 0.45) {
        await query('INSERT INTO post_likes (post_id, user_id) VALUES ($1,$2) ON CONFLICT DO NOTHING', [row.id, ids[liker]]);
      }
    }
  }

  // Comments
  const firstPosts = await query('SELECT id FROM posts ORDER BY created_at DESC LIMIT 4');
  const comments = ['This looks amazing! 🔥', 'Count me in.', 'Great shot!', 'See you there ☕️'];
  for (let i = 0; i < firstPosts.rows.length; i += 1) {
    const commenters = Object.keys(ids).filter((u) => u !== 'admin');
    await query('INSERT INTO comments (post_id, author_id, body) VALUES ($1,$2,$3)',
      [firstPosts.rows[i].id, ids[commenters[i % commenters.length]], comments[i]]);
  }

  // Stories
  for (const [username, media, caption] of [
    ['hanna.events', img('1501281668745-f7f57925c3b4', 700), 'Buna before the rehearsal'],
    ['selam', img('1502920917128-1aa500764cbd', 700), 'Sunset over Entoto'],
    ['merkato', img('1501339847302-ac426a4a7cbb', 700), 'Fresh roast at Merkato'],
  ]) {
    await query('INSERT INTO stories (author_id, media_url, caption) VALUES ($1,$2,$3)',
      [ids[username], media, caption]);
  }

  // Events
  for (const ev of EVENTS) {
    const row = await one(
      `INSERT INTO events (organizer_id, kind, title, slug, description, cover_url, category, starts_at, ends_at,
         venue_name, address, city, lat, lng, is_paid, price, capacity, requires_approval, is_featured)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,($8::timestamptz + interval '4 hours'),$9,$10,$11,$12,$13,$14,$15,$16,$17,$18)
       RETURNING id`,
      [ids[ev.organizer], ev.kind, ev.title, `${ev.title.toLowerCase().replace(/[^a-z0-9]+/g, '-')}-${Math.random().toString(36).slice(2, 6)}`,
       ev.description, ev.cover, ev.category, at(ev.days, ev.hours ?? 18), ev.venue, ev.address, ev.city,
       ev.lat, ev.lng, ev.paid, ev.price, ev.capacity, ev.approval || false, ev.featured || false]
    );
    if (ev.paid) {
      await query('INSERT INTO ticket_types (event_id, name, price, quantity) VALUES ($1,$2,$3,$4)',
        [row.id, 'General Admission', ev.price, ev.capacity]);
      await query('INSERT INTO ticket_types (event_id, name, price, quantity) VALUES ($1,$2,$3,$4)',
        [row.id, 'VIP Front Row', Number(ev.price) * 2, Math.max(10, Math.round(ev.capacity / 5))]);
    }
    await query(
      `INSERT INTO conversations (type, title, event_id, created_by) VALUES ('event',$1,$2,$3)`,
      [`${ev.title} — event chat`, row.id, ids[ev.organizer]]
    );
    await query(
      `INSERT INTO conversation_members (conversation_id, user_id, role)
       SELECT id, $1, 'admin' FROM conversations WHERE event_id = $2`,
      [ids[ev.organizer], row.id]
    );
  }

  const eventRows = await query('SELECT id, title, organizer_id, price, is_paid FROM events ORDER BY starts_at');
  // Registrations: selam attends first three, abebe two
  const attending = [
    ['selam', 0, 'attending'], ['abebe', 0, 'attending'], ['dawit.dev', 0, 'attending'],
    ['selam', 1, 'attending'], ['dawit.dev', 1, 'attending'], ['abebe', 1, 'interested'],
    ['selam', 2, 'attending'], ['hanna.events', 2, 'interested'],
    ['selam', 4, 'attending'], ['dawit.dev', 4, 'attending'], ['abebe', 5, 'attending'],
  ];
  for (const [username, index, status] of attending) {
    const ev = eventRows.rows[index];
    if (!ev) continue;
    const code = status === 'attending' ? `EH-DEMO-${username.slice(0, 3).toUpperCase()}-${index}` : null;
    await query(
      `INSERT INTO event_registrations (event_id, user_id, status, ticket_code) VALUES ($1,$2,$3,$4)
       ON CONFLICT DO NOTHING`,
      [ev.id, ids[username], status, code]
    );
    await query(
      `INSERT INTO conversation_members (conversation_id, user_id)
       SELECT id, $1 FROM conversations WHERE event_id = $2 ON CONFLICT DO NOTHING`,
      [ids[username], ev.id]
    );
  }

  // Reviews
  await query(
    `INSERT INTO reviews (event_id, user_id, rating, body, is_verified)
     VALUES ($1,$2,5,'Beautiful evening, great sound and easy entry with the QR ticket.',true)
     ON CONFLICT DO NOTHING`,
    [eventRows.rows[0].id, ids['abebe']]
  );
  await query(
    `INSERT INTO reviews (event_id, user_id, rating, body, is_verified)
     VALUES ($1,$2,4,'Good talks and friendly crowd. The room was a little full.',true)
     ON CONFLICT DO NOTHING`,
    [eventRows.rows[1].id, ids['selam']]
  );

  // Communities
  for (const c of COMMUNITIES) {
    const row = await one(
      `INSERT INTO communities (owner_id, name, slug, description, cover_url, category)
       VALUES ($1,$2,$3,$4,$5,$6) RETURNING id`,
      [ids[c.owner], c.name, c.name.toLowerCase().replace(/[^a-z0-9]+/g, '-'), c.description, c.cover, c.category]
    );
    for (const member of Object.keys(ids)) {
      if (member === 'admin') continue;
      if (Math.random() > 0.4 || member === c.owner) {
        await query('INSERT INTO community_members (community_id, user_id, role) VALUES ($1,$2,$3) ON CONFLICT DO NOTHING',
          [row.id, ids[member], member === c.owner ? 'admin' : 'member']);
      }
    }
    const postAuthor = ids[c.owner];
    await query('INSERT INTO posts (author_id, body, community_id) VALUES ($1,$2,$3)',
      [postAuthor, `Welcome to ${c.name}! Introduce yourself in the comments.`, row.id]);
  }

  // Direct conversations
  const direct = await one(
    `INSERT INTO conversations (type, created_by) VALUES ('direct', $1) RETURNING id`, [ids['selam']]
  );
  await query(`INSERT INTO conversation_members (conversation_id, user_id) VALUES ($1,$2),($1,$3)`,
    [direct.id, ids['selam'], ids['dawit.dev']]);
  await query(
    `INSERT INTO messages (conversation_id, sender_id, body, created_at) VALUES
      ($1,$2,'Are you coming to the Flutter meetup?', now() - interval '3 hours'),
      ($1,$3,'Yes, I am giving the design systems talk.', now() - interval '2 hours 55 minutes'),
      ($1,$2,'Perfect. See you there 👋', now() - interval '2 hours 50 minutes')`,
    [direct.id, ids['selam'], ids['dawit.dev']]
  );

  // Notifications
  await query(
    `INSERT INTO notifications (user_id, actor_id, type, entity_type, entity_id, body)
     VALUES ($1,$2,'follow','user',$3,'Dawit Bekele started following you')`,
    [ids['selam'], ids['dawit.dev'], ids['dawit.dev']]
  );

  // Badges
  const badges = [
    ['social_explorer', 'Social Explorer', 'Shared 10 posts', 'explore', 50],
    ['event_enthusiast', 'Event Enthusiast', 'Joined 5 events', 'event', 120],
    ['community_builder', 'Community Builder', 'Active community member', 'groups', 200],
    ['networking_champion', 'Networking Champion', 'Made 10 connections', 'handshake', 300],
    ['active_contributor', 'Active Contributor', 'Consistently valuable contributions', 'star', 500],
  ];
  for (const [code, name, description, icon, points] of badges) {
    await query(
      `INSERT INTO badges (code, name, description, icon, points) VALUES ($1,$2,$3,$4,$5) ON CONFLICT (code) DO NOTHING`,
      [code, name, description, icon, points]
    );
  }
  await query(
    `UPDATE users SET points = 250 WHERE username IN ('hanna.events','dawit.dev','selam')`
  );
  await query(
    `INSERT INTO user_badges (user_id, badge_id)
     SELECT u.id, b.id FROM users u, badges b WHERE u.username IN ('hanna.events','dawit.dev','selam')
       AND b.points <= u.points ON CONFLICT DO NOTHING`
  );

  console.log('[seed] done');
  console.log('[seed] login: admin@ethiohub.app / Admin1234');
  console.log('[seed] login: hanna@ethiohub.app / Password123');
  await pool.end();
}

main().catch(async (err) => {
  console.error('[seed] failed:', err);
  await pool.end();
  process.exit(1);
});
