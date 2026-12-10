import { http } from '@kit.NetworkKit';
import { RawRow } from './CloudFlow';

/** 云函数网关地址（CloudBase HTTP 访问服务，路由 /campus → 事件函数 campus-api）。 */
export const API_URL: string = 'https://woxihuanchibing-d5fi2q3b743afb0f-1469510868.ap-shanghai.app.tcloudbase.com/campus';

/**
 * 一次云端调用的结果。
 * offline=true 表示请求根本没到达服务器（断网/超时/DNS），
 * 与业务失败（ok=false 且 offline=false）区分开：前者进离线只读，后者提示文案即可。
 */
export interface ApiResult {
  ok: boolean;
  /** 失败文案：业务错误来自云端，offline 时为固定网络提示 */
  error: string;
  code: string;
  offline: boolean;
  /** 云端 data 字段（对象）；无 data 时为 null */
  data: RawRow | null;
}

function textOf(raw: RawRow, key: string): string {
  const v = raw[key];
  return typeof v === 'string' ? (v as string) : '';
}

/** 云端统一请求体：{ action, data }。 */
interface ApiEnvelope {
  action: string;
  data: Object;
}

/**
 * 云端接口客户端：统一 POST { action, data }，自动带 Bearer 令牌。
 * 任何网络层异常都收敛成 offline 结果，页面不需要自己 try/catch。
 */
export class Api {
  static async post(action: string, data: Object, token: string): Promise<ApiResult> {
    const client = http.createHttp();
    try {
      const header: Record<string, string> = { 'Content-Type': 'application/json' };
      if (token.length > 0) {
        header['Authorization'] = 'Bearer ' + token;
      }
      const payload: ApiEnvelope = { action: action, data: data };
      const resp = await client.request(API_URL, {
        method: http.RequestMethod.POST,
        header: header,
        body: JSON.stringify(payload),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 8000,
        readTimeout: 12000
      });
      const text = typeof resp.result === 'string' ? (resp.result as string) : JSON.stringify(resp.result);
      const parsed = JSON.parse(text) as RawRow;
      const okFlag = parsed['ok'] === true;
      const dataRaw = parsed['data'];
      const hasData = dataRaw !== null && dataRaw !== undefined && typeof dataRaw === 'object';
      const errText = textOf(parsed, 'error');
      return {
        ok: okFlag,
        error: okFlag ? '' : (errText.length > 0 ? errText : '请求失败，请稍后重试'),
        code: textOf(parsed, 'code'),
        offline: false,
        data: hasData ? (dataRaw as RawRow) : null
      };
    } catch (e) {
      return {
        ok: false,
        error: '网络不可用，当前为离线模式',
        code: 'OFFLINE',
        offline: true,
        data: null
      };
    } finally {
      client.destroy();
    }
  }
}
