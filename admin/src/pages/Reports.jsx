import { useEffect, useState } from 'react';
import { api, fmtDate } from '../api.js';

const STATUSES = ['open', 'reviewing', 'resolved', 'dismissed'];

export default function Reports() {
  const [reports, setReports] = useState([]);
  const [status, setStatus] = useState('open');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);

  const load = () => {
    setLoading(true);
    const params = new URLSearchParams();
    if (status) params.set('status', status);
    api(`/admin/reports?${params}`)
      .then((data) => setReports(data.reports))
      .catch((e) => setError(e.message))
      .finally(() => setLoading(false));
  };

  useEffect(() => { load(); /* eslint-disable-next-line */ }, [status]);

  const resolve = async (id, nextStatus, removeContent = false) => {
    try {
      await api(`/admin/reports/${id}`, { method: 'PATCH', body: { status: nextStatus, removeContent } });
      load();
    } catch (e) {
      setError(e.message);
    }
  };

  return (
    <>
      <div className="page-head">
        <div>
          <h1 className="page-title">Moderation</h1>
          <div className="page-sub">Reports about posts, events, accounts and messages</div>
        </div>
        <span className="badge amber">{reports.length} in view</span>
      </div>

      {error && <div className="error">{error}</div>}

      <div className="card">
        <div className="toolbar">
          {['open', 'reviewing', 'resolved', 'dismissed', ''].map((value) => (
            <button
              key={value || 'all'}
              className={`btn small ${status === value ? '' : 'ghost'}`}
              onClick={() => setStatus(value)}
            >
              {value || 'All'}
            </button>
          ))}
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Reported</th>
                <th>Type</th>
                <th>Reason</th>
                <th>Reporter</th>
                <th>Created</th>
                <th>Status</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {loading && <tr><td colSpan={7} className="empty">Loading reports…</td></tr>}
              {!loading && reports.length === 0 && (
                <tr><td colSpan={7} className="empty">No reports in this state. The queue is clear.</td></tr>
              )}
              {reports.map((report) => (
                <tr key={report.id}>
                  <td>
                    <div className="cell-main">{report.target_label || report.target_id}</div>
                    <div className="cell-sub">{report.details || 'No details'}</div>
                  </td>
                  <td><span className="badge">{report.target_type}</span></td>
                  <td>{report.reason}</td>
                  <td className="cell-sub">@{report.reporter_username}</td>
                  <td className="cell-sub">{fmtDate(report.created_at)}</td>
                  <td>
                    <span className={`badge ${report.status === 'resolved' ? 'green' : report.status === 'open' ? 'red' : 'amber'}`}>
                      {report.status}
                    </span>
                  </td>
                  <td>
                    <div className="chip-row">
                      {report.status === 'open' && (
                        <button className="btn ghost small" onClick={() => resolve(report.id, 'reviewing')}>Review</button>
                      )}
                      <button className="btn small" onClick={() => resolve(report.id, 'resolved', true)}>Resolve & remove</button>
                      <button className="btn ghost small" onClick={() => resolve(report.id, 'dismissed')}>Dismiss</button>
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
