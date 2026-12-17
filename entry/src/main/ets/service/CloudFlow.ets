import { Listing } from '../model/Listing';
import { Trade, TradeStep } from '../model/Trade';
import { Demand } from '../model/Demand';
import { Message } from '../model/Message';
import { Account } from '../model/Account';

/**
 * 云端数据适配层（纯函数，可单测）：
 * 1) 注册登录表单校验，文案与云函数规则保持一致，避免「前端过了后端不过」；
 * 2) 把云端返回的宽松 JSON 行收敛成强类型模型，缺字段/类型不符一律回落默认值，绝不抛异常。
 *
 * 云端字段是驼峰（meetupLocation/sellerId/buyerId），与本地模型同名，
 * 只有数据库列名是蛇形，转换在云函数里完成，这里不重复做映射。
 */

/** JSON.parse 出来的行：先当宽松 Record，再逐字段收敛。 */
export type RawRow = Record<string, Object>;

/**
 * 云端请求入参：ArkTS 要求对象字面量必须对应显式声明的接口，
 * 不能直接写成 Record，所以每个接口的入参都声明一个结构。
 */
export interface LoginInput {
  phone: string;
  password: string;
}

export interface RegisterInput {
  phone: string;
  name: string;
  password: string;
}

export interface ListingInput {
  title: string;
  category: string;
  price: number;
  description: string;
  condition: string;
  campus: string;
  meetupLocation: string;
  images: string[];
}

export interface DemandInput {
  text: string;
  category: string;
  /** 空串表示未设预算（云端按 null 处理） */
  budget: number | string;
  budgetMin: number;
  condition: string;
  campus: string;
}

export interface ListingIdInput {
  listingId: string;
}

export interface TradeBookInput {
  tradeId: string;
  appointment: string;
}

export interface TradeIdInput {
  tradeId: string;
}

export interface MessageIdInput {
  id: string;
}

export interface UploadImageInput {
  base64: string;
  ext: string;
}

/** 单张图片上限，与云函数 IMAGE_TOO_LARGE 规则一致。 */
export const MAX_IMAGE_BYTES: number = 2 * 1024 * 1024;

/**
 * 从本地 URI / 路径取扩展名：仅放行云存储白名单里的 png/jpeg/webp，
 * 其余（jpg、未知格式、无扩展名）一律按 jpg 处理，保证云端 contentType 合法。
 */
export function imageExtOf(uri: string): string {
  const clean = uri.split('?')[0].split('#')[0];
  const parts = clean.split('/');
  const name = parts.length > 0 ? parts[parts.length - 1] : '';
  const dot = name.lastIndexOf('.');
  const ext = dot >= 0 ? name.substring(dot + 1).toLowerCase() : '';
  if (ext === 'png' || ext === 'jpeg' || ext === 'webp') {
    return ext;
  }
  return 'jpg';
}

/** 上传前的大小预检：返回空串表示通过，否则返回与云端一致的提示文案。 */
export function checkImageBytes(size: number): string {
  if (size > MAX_IMAGE_BYTES) {
    return '图片不能超过 2MB';
  }
  return '';
}

function str(raw: RawRow, key: string): string {
  const v = raw[key];
  return typeof v === 'string' ? (v as string) : '';
}

function num(raw: RawRow, key: string): number {
  const v = raw[key];
  if (typeof v === 'number') {
    return v as number;
  }
  if (typeof v === 'string') {
    const parsed = Number(v as string);
    return isNaN(parsed) ? 0 : parsed;
  }
  return 0;
}

function bool(raw: RawRow, key: string): boolean {
  return raw[key] === true;
}

/** 字符串数组字段：非数组或含非字符串元素时只保留合法项。 */
export function strList(raw: RawRow, key: string): string[] {
  const out: string[] = [];
  const v = raw[key];
  if (!Array.isArray(v)) {
    return out;
  }
  const arr = v as Object[];
  for (const item of arr) {
    if (typeof item === 'string') {
      out.push(item as string);
    }
  }
  return out;
}

/** 对象数组字段：非数组或含 null/标量时只保留合法项。 */
export function objList(raw: RawRow, key: string): RawRow[] {
  const out: RawRow[] = [];
  const v = raw[key];
  if (!Array.isArray(v)) {
    return out;
  }
  const arr = v as Object[];
  for (const item of arr) {
    if (item !== null && typeof item === 'object') {
      out.push(item as RawRow);
    }
  }
  return out;
}

// ---------------------------------------------------------------- 表单校验

/** 手机号：11 位、1 开头；返回空串表示通过。 */
export function checkPhone(value: string): string {
  const v = (value === null || value === undefined ? '' : value).trim();
  if (v.length === 0) {
    return '请填写手机号';
  }
  if (!/^1\d{10}$/.test(v)) {
    return '手机格式无效';
  }
  return '';
}

/** 姓名：必填、不超过 10 个字；返回空串表示通过。 */
export function checkName(value: string): string {
  const v = (value === null || value === undefined ? '' : value).trim();
  if (v.length === 0) {
    return '请填写姓名';
  }
  if (v.length > 10) {
    return '姓名不能超过 10 个字';
  }
  return '';
}

/** 密码：必填、至少 6 位；返回空串表示通过。 */
export function checkPassword(value: string): string {
  const v = value === null || value === undefined ? '' : value;
  if (v.length === 0) {
    return '请填写密码';
  }
  if (v.length < 6) {
    return '密码至少 6 位';
  }
  return '';
}

// ---------------------------------------------------------------- 行 → 模型

export function toListing(raw: RawRow): Listing {
  return {
    id: str(raw, 'id'),
    title: str(raw, 'title'),
    category: str(raw, 'category'),
    price: num(raw, 'price'),
    description: str(raw, 'description'),
    condition: str(raw, 'condition'),
    campus: str(raw, 'campus'),
    meetupLocation: str(raw, 'meetupLocation'),
    sellerId: str(raw, 'sellerId'),
    images: strList(raw, 'images'),
    createdAt: str(raw, 'createdAt'),
    status: str(raw, 'status'),
    sold: bool(raw, 'sold'),
    sellerName: str(raw, 'sellerName')
  };
}

export function toTrade(raw: RawRow): Trade {
  const steps: TradeStep[] = [];
  for (const s of objList(raw, 'steps')) {
    steps.push({
      label: str(s, 'label'),
      time: str(s, 'time'),
      note: str(s, 'note'),
      state: str(s, 'state')
    });
  }
  return {
    id: str(raw, 'id'),
    listingId: str(raw, 'listingId'),
    title: str(raw, 'title'),
    price: num(raw, 'price'),
    status: str(raw, 'status'),
    steps: steps,
    buyerId: str(raw, 'buyerId'),
    sellerId: str(raw, 'sellerId')
  };
}

export function toDemand(raw: RawRow): Demand {
  const budgetRaw = raw['budget'];
  const hasBudget = budgetRaw !== null && budgetRaw !== undefined;
  return {
    id: str(raw, 'id'),
    text: str(raw, 'text'),
    category: str(raw, 'category'),
    budget: hasBudget ? num(raw, 'budget') : null,
    budgetMin: num(raw, 'budgetMin'),
    condition: str(raw, 'condition'),
    campus: str(raw, 'campus'),
    ownerId: str(raw, 'ownerId'),
    ownerName: str(raw, 'ownerName'),
    createdAt: str(raw, 'createdAt')
  };
}

export function toMessage(raw: RawRow): Message {
  return {
    id: str(raw, 'id'),
    tradeId: str(raw, 'tradeId'),
    kind: str(raw, 'kind'),
    title: str(raw, 'title'),
    body: str(raw, 'body'),
    time: str(raw, 'time'),
    read: bool(raw, 'read')
  };
}

export function toAccount(raw: RawRow): Account {
  return {
    uid: str(raw, 'uid'),
    phone: str(raw, 'phone'),
    name: str(raw, 'name'),
    createdAt: str(raw, 'createdAt')
  };
}
