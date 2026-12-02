import { Listing } from '../model/Listing';

/**
 * 存储后端接缝：应用用 Preferences 实现，测试用内存实现。
 * LocalStore 只依赖此接口，保持纯逻辑、可独立测试（08 文档要求）。
 */
export interface StoreBackend {
  read(key: string): string | null;
  write(key: string, value: string): void;
}

export class MemoryBackend implements StoreBackend {
  private data: Map<string, string> = new Map();

  read(key: string): string | null {
    const v = this.data.get(key);
    return v === undefined ? null : v;
  }

  write(key: string, value: string): void {
    this.data.set(key, value);
  }
}

const KEY_LISTINGS = 'listings';
const KEY_FAVORITES = 'favorites';

export class LocalStore {
  private backend: StoreBackend;
  private listings: Listing[] = [];
  private favorites: string[] = [];

  constructor(backend: StoreBackend) {
    this.backend = backend;
    this.listings = this.loadList(KEY_LISTINGS);
    const rawFav = this.backend.read(KEY_FAVORITES);
    this.favorites = this.parseArray<string>(rawFav);
  }

  /** 容错解析：本地数据损坏时回退空数组，避免启动崩溃。 */
  private parseArray<T>(raw: string | null): T[] {
    if (raw === null || raw.length === 0) {
      return [];
    }
    try {
      const v = JSON.parse(raw) as T[];
      return Array.isArray(v) ? v : [];
    } catch (e) {
      return [];
    }
  }

  private loadList(key: string): Listing[] {
    return this.parseArray<Listing>(this.backend.read(key));
  }

  private saveListings(): void {
    this.backend.write(KEY_LISTINGS, JSON.stringify(this.listings));
  }

  addListing(item: Listing): void {
    this.listings.push(item);
    this.saveListings();
  }

  listListings(): Listing[] {
    return this.listings.slice();
  }

  getListing(id: string): Listing | null {
    for (const item of this.listings) {
      if (item.id === id) {
        return item;
      }
    }
    return null;
  }

  isFavorite(id: string): boolean {
    return this.favorites.includes(id);
  }

  toggleFavorite(id: string): void {
    const idx = this.favorites.indexOf(id);
    if (idx >= 0) {
      this.favorites.splice(idx, 1);
    } else {
      this.favorites.push(id);
    }
    this.backend.write(KEY_FAVORITES, JSON.stringify(this.favorites));
  }
}