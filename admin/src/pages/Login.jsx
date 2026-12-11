import { useState } from 'react';
import { useAuth } from '../auth.jsx';

export default function Login() {
  const { login } = useAuth();
  const [identifier, setIdentifier] = useState('admin@ethiohub.app');
  const [password, setPassword] = useState('Admin1234');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);

  const submit = async (event) => {
    event.preventDefault();
    setBusy(true);
    setError('');
    try {
      await login(identifier.trim(), password);
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="login-wrap">
      <section className="login-hero">
        <div className="brand">
          <div className="brand-mark" style={{ background: 'rgba(255,255,255,0.2)' }}>EH</div>
          <div>
            <div className="brand-name" style={{ color: '#fff' }}>EthioHub</div>
            <div className="brand-sub" style={{ color: 'rgba(255,255,255,0.7)' }}>Operations console</div>
          </div>
        </div>
        <div>
          <h1>Run the community,<br />not just the feed.</h1>
          <p>
            Moderate content, verify organizers, review events, and follow platform growth —
            all from one admin workspace.
          </p>
        </div>
        <p style={{ fontSize: 12 }}>© 2026 EthioHub. Addis Ababa.</p>
      </section>
      <section className="login-panel">
        <form className="login-box" onSubmit={submit}>
          <h2>Admin sign in</h2>
          <p>Use your platform administrator or moderator account.</p>
          {error && <div className="error">{error}</div>}
          <div className="field">
            <label htmlFor="identifier">Email or username</label>
            <input
              id="identifier"
              className="input"
              value={identifier}
              onChange={(e) => setIdentifier(e.target.value)}
              autoComplete="username"
              required
            />
          </div>
          <div className="field">
            <label htmlFor="password">Password</label>
            <input
              id="password"
              className="input"
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              autoComplete="current-password"
              required
            />
          </div>
          <button className="btn" style={{ width: '100%' }} disabled={busy}>
            {busy ? 'Signing in…' : 'Sign in'}
          </button>
          <div className="hint">Demo: admin@ethiohub.app / Admin1234</div>
        </form>
      </section>
    </div>
  );
}
