import { useEffect, useState } from 'react';
import {
  Area, AreaChart, CartesianGrid, Cell, Pie, PieChart, ResponsiveContainer, Tooltip, XAxis, YAxis,
} from 'recharts';
import { api, fmtDay } from '../api.js';

const COLORS = ['#5b4bff', '#00c2a8', '#ff5c7a', '#f5a623', '#7c5cff', '#22b573', '#4f8cff'];

export default function Dashboard() {
  const [data, setData] = useState(null);
  const [error, setError] = useState('');

  useEffect(() => {
    api('/admin/stats').then(setData).catch((e) => setError(e.message));
  }, []);

  if (error) return <div className="error">{error}</div>;
  if (!data) return <div className="empty">Loading analytics…</div>;

  const { totals, growth, categories } = data;
  const chart = growth.map((row) => ({ ...row, label: fmtDay(row.day) }));

  const cards = [
    { label: 'Total users', value: totals.users, hint: `+${totals.new_users} this week`, icon: '👥' },
    { label: 'Events', value: totals.events, hint: `${totals.meetups} meetups`, icon: '🎟️' },
    { label: 'Registrations', value: totals.registrations, hint: 'Attending', icon: '✅' },
    { label: 'Community posts', value: totals.posts, hint: `${totals.messages} messages`, icon: '💬' },
    { label: 'Communities', value: totals.communities, hint: `${totals.business_accounts} business accounts`, icon: '🌍' },
    { label: 'Verified users', value: totals.verified_users, hint: 'Organizers & businesses', icon: '🔰' },
    { label: 'Open reports', value: totals.open_reports, hint: 'Needs review', icon: '🛡️' },
    { label: 'Ticket revenue', value: `${Number(totals.event_revenue).toLocaleString()} ETB`, hint: 'Paid events', icon: '💳' },
  ];

  return (
    <>
      <div className="page-head">
        <div>
          <h1 className="page-title">Platform overview</h1>
          <div className="page-sub">Live numbers from the EthioHub API</div>
        </div>
        <span className="badge green">API connected</span>
      </div>

      <div className="grid grid-4">
        {cards.map((card) => (
          <div className="card" key={card.label}>
            <div className="stat-top">
              <span className="stat-label">{card.label}</span>
              <span className="stat-icon">{card.icon}</span>
            </div>
            <div className="stat-value">{card.value}</div>
            <div className="stat-hint">{card.hint}</div>
          </div>
        ))}
      </div>

      <div className="grid grid-2" style={{ marginTop: 16 }}>
        <div className="card">
          <p className="section-title">Growth — last 14 days</p>
          <p className="section-sub">New users, posts and event registrations</p>
          <ResponsiveContainer width="100%" height={270}>
            <AreaChart data={chart} margin={{ top: 8, right: 8, left: -20, bottom: 0 }}>
              <defs>
                <linearGradient id="users" x1="0" y1="0" x2="0" y2="1">
                  <stop offset="0%" stopColor="#5b4bff" stopOpacity={0.35} />
                  <stop offset="100%" stopColor="#5b4bff" stopOpacity={0} />
                </linearGradient>
                <linearGradient id="posts" x1="0" y1="0" x2="0" y2="1">
                  <stop offset="0%" stopColor="#00c2a8" stopOpacity={0.3} />
                  <stop offset="100%" stopColor="#00c2a8" stopOpacity={0} />
                </linearGradient>
              </defs>
              <CartesianGrid strokeDasharray="3 3" stroke="#f0f0f7" vertical={false} />
              <XAxis dataKey="label" tick={{ fontSize: 11, fill: '#77778c' }} axisLine={false} tickLine={false} />
              <YAxis tick={{ fontSize: 11, fill: '#77778c' }} axisLine={false} tickLine={false} allowDecimals={false} />
              <Tooltip />
              <Area type="monotone" dataKey="users" stroke="#5b4bff" fill="url(#users)" strokeWidth={2.5} name="Users" />
              <Area type="monotone" dataKey="posts" stroke="#00c2a8" fill="url(#posts)" strokeWidth={2.5} name="Posts" />
            </AreaChart>
          </ResponsiveContainer>
        </div>

        <div className="card">
          <p className="section-title">Events by category</p>
          <p className="section-sub">What the community is organising</p>
          {categories.length === 0 ? (
            <div className="empty">No events yet</div>
          ) : (
            <ResponsiveContainer width="100%" height={270}>
              <PieChart>
                <Pie data={categories} dataKey="count" nameKey="category" innerRadius={62} outerRadius={98} paddingAngle={3}>
                  {categories.map((entry, index) => (
                    <Cell key={entry.category} fill={COLORS[index % COLORS.length]} />
                  ))}
                </Pie>
                <Tooltip />
              </PieChart>
            </ResponsiveContainer>
          )}
          <div className="chip-row">
            {categories.map((c, i) => (
              <span className="badge" key={c.category}>
                <span style={{ width: 8, height: 8, borderRadius: 4, background: COLORS[i % COLORS.length] }} />
                {c.category} · {c.count}
              </span>
            ))}
          </div>
        </div>
      </div>

      <div className="grid grid-3" style={{ marginTop: 16 }}>
        <div className="card">
          <p className="section-title">Gamification</p>
          <p className="section-sub">Points drive badges and leaderboards</p>
          <p style={{ fontSize: 13, color: 'var(--muted)', lineHeight: 1.6 }}>
            Users earn points for posts, comments, connections and event attendance. Badges unlock at
            50, 120, 200, 300 and 500 points.
          </p>
          <div className="chip-row" style={{ marginTop: 10 }}>
            <span className="badge purple">Social Explorer</span>
            <span className="badge purple">Event Enthusiast</span>
            <span className="badge purple">Community Builder</span>
          </div>
        </div>
        <div className="card">
          <p className="section-title">Moderation queue</p>
          <p className="section-sub">Reported posts, events and accounts</p>
          <div className="stat-value" style={{ fontSize: 32 }}>{totals.open_reports}</div>
          <a className="btn ghost small" href="/reports" style={{ marginTop: 8, display: 'inline-block' }}>
            Open moderation
          </a>
        </div>
        <div className="card">
          <p className="section-title">Revenue</p>
          <p className="section-sub">Paid event tickets</p>
          <div className="stat-value" style={{ fontSize: 32 }}>
            {Number(totals.event_revenue).toLocaleString()} <span style={{ fontSize: 13, color: 'var(--muted)' }}>ETB</span>
          </div>
          <p className="stat-hint">Payments are recorded on registration.</p>
        </div>
      </div>
    </>
  );
}
