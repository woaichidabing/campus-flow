import { Session } from '../entry/src/main/ets/service/Session';
import { MemoryBackend } from '../entry/src/main/ets/service/LocalStore';
import { Account } from '../entry/src/main/ets/model/Account';

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

const demo: Account = { uid: 'U001', phone: '13800138000', name: '校园小达人', createdAt: '12-10 02:09' };

// 初始：未登录
const b1 = new MemoryBackend();
const s1 = new Session(b1);
ok(s1.isLoggedIn() === false, '初始未登录');
ok(s1.token() === '', '初始无令牌');
ok(s1.account() === null, '初始无账号');

// 登录后
s1.save('tok-abc', demo);
ok(s1.isLoggedIn() === true, '保存后已登录');
ok(s1.token() === 'tok-abc', '令牌可读');
const acc = s1.account();
ok(acc !== null && acc.uid === 'U001', '账号 uid');
ok(acc !== null && acc.phone === '13800138000', '账号手机号');
ok(acc !== null && acc.name === '校园小达人', '账号姓名');

// 同一后端重新构造：模拟杀进程后重启，登录态仍在
const s2 = new Session(b1);
ok(s2.isLoggedIn() === true, '重启后仍登录');
ok(s2.token() === 'tok-abc', '重启后令牌仍在');
ok(s2.account() !== null && s2.account()!.name === '校园小达人', '重启后账号仍在');

// 登出：令牌与账号都清空，重启后仍未登录
s2.clear();
ok(s2.isLoggedIn() === false, '登出后未登录');
ok(s2.token() === '', '登出后令牌清空');
ok(s2.account() === null, '登出后账号清空');
const s3 = new Session(b1);
ok(s3.isLoggedIn() === false, '登出重启后仍未登录');

// 只有令牌没有账号：视为未登录（避免半截登录态）
const b2 = new MemoryBackend();
b2.write('session_token', 'tok-orphan');
const s4 = new Session(b2);
ok(s4.isLoggedIn() === false, '有令牌无账号视为未登录');

// 账号数据损坏：容错为未登录，不抛异常
const b3 = new MemoryBackend();
b3.write('session_token', 'tok-bad');
b3.write('session_account', '{not json');
const s5 = new Session(b3);
ok(s5.isLoggedIn() === false, '账号 JSON 损坏视为未登录');
ok(s5.account() === null, '账号 JSON 损坏不返回半截账号');

// 账号缺 uid：视为未登录
const b4 = new MemoryBackend();
b4.write('session_token', 'tok-nouid');
b4.write('session_account', JSON.stringify({ phone: '13800138000', name: 'x' }));
const s6 = new Session(b4);
ok(s6.isLoggedIn() === false, '账号缺 uid 视为未登录');

// 覆盖登录：换账号后读到的都是新值
const b5 = new MemoryBackend();
const s7 = new Session(b5);
s7.save('tok-1', demo);
s7.save('tok-2', { uid: 'U002', phone: '13900139000', name: '耳机发烧友', createdAt: '12-10 02:10' });
ok(s7.token() === 'tok-2', '覆盖登录令牌更新');
ok(s7.account() !== null && s7.account()!.uid === 'U002', '覆盖登录账号更新');
const s8 = new Session(b5);
ok(s8.account() !== null && s8.account()!.uid === 'U002', '覆盖登录重启后一致');

console.log('SESSION TESTS PASSED · ' + n + ' assertions');
