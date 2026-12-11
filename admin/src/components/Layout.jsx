import { NavLink } from 'react-router-dom';
import { useAuth } from '../auth.jsx';

const items = [
  { to: '/', label: 'Dashboard', icon: '📊' },
  { to: '/users', label: 'Users', icon: '👥' },
  { to: '/events', label: 'Events', icon: '🎟️' },
  { to: '/reports', label: 'Moderation', icon: '🛡️' },
  { to: '/communities', label: 'Communities', icon: '🌍' },
];

export default function Layout({ children }) {
  const { user, logout } = useAuth();
  const initials = (user?.fullName || 'Admin')
    .split(' ')
    .map((part) => part[0])
    .slice(0, 2)
    .join('')
    .toUpperCase();

  return (
    <div className="layout">
      <aside className="sidebar">
        <div className="brand">
          <div className="brand-mark">EH</div>
          <div>
            <div className="brand-name">EthioHub</div>
            <div className="brand-sub">Admin portal</div>
          </div>
        </div>
        <nav className="nav">
          {items.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.to === '/'}
              className={({ isActive }) => `nav-link${isActive ? ' active' : ''}`}
            >
              <span aria-hidden="true">{item.icon}</span>
              {item.label}
            </NavLink>
          ))}
        </nav>
        <div className="sidebar-footer">
          <div className="user-chip">
            <div className="user-avatar">{initials}</div>
            <div>
              <div style={{ fontWeight: 600, color: 'var(--text)', fontSize: 12.5 }}>{user?.fullName}</div>
              <div style={{ fontSize: 11 }}>{user?.platformRole}</div>
            </div>
          </div>
          <button className="btn ghost small" onClick={logout} style={{ width: '100%' }}>
            Log out
          </button>
        </div>
      </aside>
      <main className="main">{children}</main>
    </div>
  );
}
