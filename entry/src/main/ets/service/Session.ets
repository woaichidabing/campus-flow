import { Account } from '../model/Account';
import { StoreBackend } from './LocalStore';
import { RawRow, toAccount } from './CloudFlow';

const KEY_TOKEN = 'session_token';
const KEY_ACCOUNT = 'session_account';

/**
 * 登录态（纯逻辑，可单测）：令牌 + 账号快照落在 StoreBackend 上。
 *
 * 只认「令牌与账号同时存在且账号有 uid」为已登录：
 * 半截登录态（只有令牌、账号 JSON 损坏、账号缺 uid）一律按未登录处理，
 * 避免页面以为已登录、接口却 401 的割裂状态。
 */
export class Session {
  private backend: StoreBackend;
  private tokenValue: string = '';
  private accountValue: Account | null = null;

  constructor(backend: StoreBackend) {
    this.backend = backend;
    const token = backend.read(KEY_TOKEN);
    this.tokenValue = token === null ? '' : token;
    const raw = backend.read(KEY_ACCOUNT);
    if (raw !== null && raw.length > 0) {
      try {
        const account = toAccount(JSON.parse(raw) as RawRow);
        if (account.uid.length > 0) {
          this.accountValue = account;
        }
      } catch (e) {
        this.accountValue = null;
      }
    }
  }

  isLoggedIn(): boolean {
    return this.tokenValue.length > 0 && this.accountValue !== null;
  }

  token(): string {
    return this.tokenValue;
  }

  account(): Account | null {
    return this.accountValue;
  }

  /** 登录/注册成功后写入；重复调用即覆盖为新账号。 */
  save(token: string, account: Account): void {
    this.tokenValue = token;
    this.accountValue = account;
    this.backend.write(KEY_TOKEN, token);
    this.backend.write(KEY_ACCOUNT, JSON.stringify(account));
  }

  /** 登出或注销后清空；落盘为空白串，重启后仍是未登录。 */
  clear(): void {
    this.tokenValue = '';
    this.accountValue = null;
    this.backend.write(KEY_TOKEN, '');
    this.backend.write(KEY_ACCOUNT, '');
  }
}
