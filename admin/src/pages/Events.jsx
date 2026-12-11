import { useEffect, useState } from 'react';
import { api, fmtDate } from '../api.js';

export default function Events() {
  const [events, setEvents] = useState([]);
  const [query, setQuery] = useState('');
  const [status, setStatus] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);

  const load = () => {
    setLoading(true);
    const params = new URLSearchParams();
    if (query) params.set('q', query);
    if (status) params.set('status', status);
    api(`/admin/events?${params}`)
      .then((data) => setEvents(data.events))
      .catch((e) => setError(e.message))
      .finally(() => setLoading(false));
  };

  useEffect(() => { load(); /* eslint-disable-next-line */ }, [status]);

  const update = async (id, patch) => {
    try {
      await api(`/admin/events/${id}`, { method: 'PATCH', body: patch });
      load();
    } catch (e) {
      setError(e.message);
    }
  };

  return (
    <>
      <div className="page-head">
        <div>
          <h1 className="page-title">Events</h1>
          <div className="page-sub">Review, feature or cancel published activities</div>
        </div>
        <span className="badge">{events.length} shown</span>
      </div>

      {error && <div className="error">{error}</div>}

      <div className="card">
        <div className="toolbar">
          <input
            className="input"
            placeholder="Search event title"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && load()}
          />
          <button className="btn" onClick={load}>Search</button>
          <select className="input" style={{ maxWidth: 170 }} value={status} onChange={(e) => setStatus(e.target.value)}>
            <option value="">All statuses</option>
            <option value="published">Published</option>
            <option value="draft">Draft</option>
            <option value="cancelled">Cancelled</option>
            <option value="completed">Completed</option>
          </select>
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Event</th>
                <th>Organizer</th>
                <th>Type</th>
                <th>Starts</th>
                <th>Attending</th>
                <th>Reports</th>
                <th>Status</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {loading && <tr><td colSpan={8} className="empty">Loading events…</td></tr>}
              {!loading && events.length === 0 && <tr><td colSpan={8} className="empty">No events found</td></tr>}
              {events.map((event) => (
                <tr key={event.id}>
                  <td>
                    <div className="cell-main">{event.title}</div>
                    <div className="cell-sub">{event.venue_name} · {event.city}</div>
                  </td>
                  <td className="cell-sub">@{event.organizer_username}</td>
                  <td><span className="badge">{event.kind}</span></td>
                  <td className="cell-sub">{fmtDate(event.starts_at)}</td>
                  <td>{event.attendee_count}{event.capacity ? ` / ${event.capacity}` : ''}</td>
                  <td>{event.report_count > 0 ? <span className="badge red">{event.report_count}</span> : '—'}</td>
                  <td>
                    <span className={`badge ${event.status === 'published' ? 'green' : event.status === 'cancelled' ? 'red' : 'amber'}`}>
                      {event.status}
                    </span>
                    {event.is_featured && <span className="badge purple" style={{ marginLeft: 6 }}>featured</span>}
                  </td>
                  <td>
                    <div className="chip-row">
                      <button className="btn ghost small" onClick={() => update(event.id, { isFeatured: !event.is_featured })}>
                        {event.is_featured ? 'Unfeature' : 'Feature'}
                      </button>
                      <button
                        className={`btn small ${event.status === 'cancelled' ? '' : 'danger'}`}
                        onClick={() => update(event.id, { status: event.status === 'cancelled' ? 'published' : 'cancelled' })}
                      >
                        {event.status === 'cancelled' ? 'Restore' : 'Cancel'}
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </>
  );
}
