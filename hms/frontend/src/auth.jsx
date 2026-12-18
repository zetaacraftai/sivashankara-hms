import { createContext, useContext, useEffect, useState } from 'react';
import { api, session, closeSocket, DEMO } from './api.js';

const AuthCtx = createContext(null);
export function AuthProvider({ children }) {
  const [s, setS] = useState(() => session.get());
  useEffect(() => {
    const out = () => { closeSocket(); setS(null); };
    window.addEventListener('ssh:logout', out);
    return () => window.removeEventListener('ssh:logout', out);
  }, []);
  const login = async (loginId, password) => {
    const r = await api('/auth/staff/login', { method: 'POST', body: { login: loginId, password }, token: '' });
    const ns = { token: r.token, user: r.user };
    session.set(ns); closeSocket(); setS(ns);
  };
  // Signing out starts the app afresh: every search box, filter, open patient and alarm is cleared.
  // (The in-browser demo keeps its database in the page, so there it only returns to the start screen.)
  const logout = () => {
    session.clear(); closeSocket(); setS(null);
    if (DEMO) window.location.hash = '#/'; else window.location.replace('/');
  };
  return <AuthCtx.Provider value={{ user: s?.user, token: s?.token, login, logout }}>{children}</AuthCtx.Provider>;
}
export const useAuth = () => useContext(AuthCtx);
