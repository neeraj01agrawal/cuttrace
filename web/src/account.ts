// Free saves and Pro status, kept in this browser. No server.
import { config } from './config';

const USED = 'ct_saves_used';
const KEY = 'ct_license';
const CHECKED = 'ct_license_checked';
const DAY = 86_400_000;

export const account = {
  used(): number {
    return Number(localStorage.getItem(USED) || 0);
  },
  remaining(): number {
    return Math.max(0, config.freeSaves - this.used());
  },
  isPro(): boolean {
    return !!localStorage.getItem(KEY);
  },
  canSave(): boolean {
    return this.isPro() || this.remaining() > 0;
  },
  recordSave() {
    if (!this.isPro()) localStorage.setItem(USED, String(this.used() + 1));
  },

  /** Checks a license key with Lemon Squeezy and stores it if active. */
  async activate(key: string): Promise<{ ok: boolean; message: string }> {
    const status = await validate(key.trim());
    if (status === 'active') {
      localStorage.setItem(KEY, key.trim());
      localStorage.setItem(CHECKED, String(Date.now()));
      return { ok: true, message: 'Pro unlocked. Unlimited saves on this device.' };
    }
    if (status === 'offline') return { ok: false, message: 'Could not reach the license server. Check your connection and try again.' };
    return { ok: false, message: 'That key is not active. Check the email from your purchase.' };
  },

  /** Re-checks once a day; a lapsed subscription turns Pro off. */
  async recheck() {
    const key = localStorage.getItem(KEY);
    const last = Number(localStorage.getItem(CHECKED) || 0);
    if (!key || Date.now() - last < DAY) return;
    const status = await validate(key);
    if (status === 'offline') {
      if (Date.now() - last > 7 * DAY) localStorage.removeItem(KEY);
      return;
    }
    if (status === 'active') localStorage.setItem(CHECKED, String(Date.now()));
    else localStorage.removeItem(KEY);
  },
};

async function validate(key: string): Promise<'active' | 'inactive' | 'offline'> {
  if (!key) return 'inactive';
  try {
    const res = await fetch(config.licenseApi, {
      method: 'POST',
      headers: { Accept: 'application/json' },
      body: new URLSearchParams({ license_key: key }),
    });
    const data = await res.json();
    return data.valid && data.license_key?.status === 'active' ? 'active' : 'inactive';
  } catch {
    return 'offline';
  }
}
