import { useEffect, useState } from 'react';
import { api, fmtDate } from '../api.js';

export default function Users() {
  const [users, setUsers] = useState([]);
  const [query, setQuery] = useState('');
  const [status, setStatus] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);

  const load = () => {
    setLoading(true);
    const params = new URLSearchParams();
    if (query) params.set('q', query);
    if (status) params.set('status', status);
    api(`/admin/users?${params}`)
      .then((data) => setUsers(data.users))
      .catch((e) => setError(e.message))
      .finally(() => setLoading(false));
  };

  useEffect(() => { load(); /* eslint-disable-next-line */ }, [status]);

  const update = async (id, patch) => {
    try {
      await api(`/admin/users/${id}`, { method: 'PATCH', body: patch });
      load();
    } catch (e) {
      setError(e.message);
    }
  };

  return (
    <>
      <div className="page-head">
        <div>
          <h1 className="page-title">Users</h1>
          <div className="page-sub">Accounts, roles, verification and suspension</div>
        </div>
        <span className="badge">{users.length} shown</span>
      </div>

      {error && <div className="error">{error}</div>}

      <div className="card">
        <div className="toolbar">
          <input
            className="input"
            placeholder="Search name or username"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && load()}
          />
          <button className="btn" onClick={load}>Search</button>
          <select className="input" style={{ maxWidth: 160 }} value={status} onChange={(e) => setStatus(e.target.value)}>
            <option value="">All statuses</option>
            <option value="active">Active</option>
            <option value="suspended">Suspended</option>
          </select>
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>User</th>
                <th>Type</th>
                <th>Status</th>
                <th>Followers</th>
                <th>Posts</th>
                <th>Joined</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {loading && <tr><td colSpan={7} className="empty">Loading users…</td></tr>}
              {!loading && users.length === 0 && <tr><td colSpan={7} className="empty">No users found</td></tr>}
              {users.map((user) => (
                <tr key={user.id}>
                  <td>
                    <div className="cell-main">
                      {user.full_name} {user.is_verified ? '🔰' : ''}
                    </div>
                    <div className="cell-sub">@{user.username} · {user.email || 'no email'}</div>
                  </td>
                  <td><span className="badge purple">{user.account_type}</span></td>
                  <td>
                    <span className={`badge ${user.status === 'active' ? 'green' : 'red'}`}>{user.status}</span>
                    {user.platform_role !== 'user' && <span className="badge amber" style={{ marginLeft: 6 }}>{user.platform_role}</span>}
                  </td>
                  <td>{user.follower_count}</td>
                  <td>{user.post_count}</td>
                  <td className="cell-sub">{fmtDate(user.created_at)}</td>
                  <td>
                    <div className="chip-row">
                      <button
                        className="btn ghost small"
                        onClick={() => update(user.id, { isVerified: !user.is_verified })}
                      >
                        {user.is_verified ? 'Unverify' : 'Verify'}
                      </button>
                      <button
                        className={`btn small ${user.status === 'active' ? 'danger' : ''}`}
                        onClick={() => update(user.id, { status: user.status === 'active' ? 'suspended' : 'active' })}
                      >
                        {user.status === 'active' ? 'Suspend' : 'Restore'}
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
