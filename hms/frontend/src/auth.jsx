import { createContext, useContext, useEffect, useState } from 'react';
import { api, session, closeSocket } from './api.js';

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
  const logout = () => { session.clear(); closeSocket(); setS(null); };
  return <AuthCtx.Provider value={{ user: s?.user, token: s?.token, login, logout }}>{children}</AuthCtx.Provider>;
}
export const useAuth = () => useContext(AuthCtx);
