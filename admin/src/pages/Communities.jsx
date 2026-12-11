import { useEffect, useState } from 'react';
import { api, fmtDate } from '../api.js';

export default function Communities() {
  const [communities, setCommunities] = useState([]);
  const [error, setError] = useState('');

  useEffect(() => {
    api('/admin/communities')
      .then((data) => setCommunities(data.communities))
      .catch((e) => setError(e.message));
  }, []);

  return (
    <>
      <div className="page-head">
        <div>
          <h1 className="page-title">Communities</h1>
          <div className="page-sub">Groups, owners and membership</div>
        </div>
        <span className="badge">{communities.length} communities</span>
      </div>

      {error && <div className="error">{error}</div>}

      <div className="grid grid-3">
        {communities.map((community) => (
          <div className="card" key={community.id}>
            <div className="stat-top">
              <span className="badge purple">{community.category}</span>
              <span className="badge">{community.visibility}</span>
            </div>
            <p className="section-title" style={{ marginTop: 12, fontSize: 16 }}>{community.name}</p>
            <p className="section-sub" style={{ lineHeight: 1.5 }}>{community.description}</p>
            <div className="stat-top" style={{ borderTop: '1px solid var(--border)', paddingTop: 12 }}>
              <div>
                <div className="cell-main">{community.member_count} members</div>
                <div className="cell-sub">Owner @{community.owner_username}</div>
              </div>
              <div className="cell-sub">{fmtDate(community.created_at)}</div>
            </div>
          </div>
        ))}
        {communities.length === 0 && (
          <div className="card empty" style={{ gridColumn: '1 / -1' }}>No communities yet.</div>
        )}
      </div>
    </>
  );
}
