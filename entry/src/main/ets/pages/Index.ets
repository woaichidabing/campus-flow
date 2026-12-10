import { Theme } from '../common/Theme';
import { Listing } from '../model/Listing';
import { AppStore } from '../service/AppStore';
import { searchListings } from '../service/Query';
import { CategoryTab } from '../components/CategoryTab';
import { ProductCard } from '../components/ProductCard';
import { HomeTabBar } from '../components/HomeTabBar';
import { DetailPage } from './DetailPage';
import { PublishPage } from './PublishPage';
import { WantPage } from './WantPage';
import { MatchPage } from './MatchPage';
import { FavoritesPage } from './FavoritesPage';
import { ProfilePage } from './ProfilePage';
import { TradePage } from './TradePage';
import { CampusPage } from './CampusPage';
import { StatsPage } from './StatsPage';
import { MyPublishPage } from './MyPublishPage';
import { MessagePage } from './MessagePage';
import { VerifyPage } from './VerifyPage';
import { SettingsPage } from './SettingsPage';
import { AddressPage } from './AddressPage';
import { LoginPage } from './LoginPage';
import { RegisterPage } from './RegisterPage';
import { CloudStore } from '../service/CloudStore';
import { unreadCount } from '../service/MessageFlow';
import { DEFAULT_CAMPUS } from '../data/Campus';

interface EntryItem {
  icon: Resource;
  color: string;
  tint: string;
  title: string;
  sub: string;
}

const ENTRIES: EntryItem[] = [
  { icon: $r('sys.symbol.bag_fill'), color: Theme.ORANGE, tint: Theme.ORANGE_LIGHT, title: '闲置市场', sub: '出售闲置' },
  { icon: $r('sys.symbol.magnifyingglass'), color: Theme.GREEN, tint: Theme.GREEN_LIGHT, title: '求购专区', sub: '发布需求' },
  { icon: $r('sys.symbol.star_fill'), color: Theme.PRIMARY, tint: Theme.PRIMARY_LIGHT, title: '智能匹配', sub: '精准推荐' }
];

/**
 * 首页 + 主导航容器 —— 视觉基准第 1 屏。
 * 数据来自 AppStore（本地持久化）；详情/发布经 Navigation 压栈。
 */
@Entry
@Component
struct Index {
  @State currentTab: number = 0;
  @State searchText: string = '';
  @State listings: Listing[] = [];
  /** 当前展示的商品：全量或按搜索词过滤后的结果 */
  @State shown: Listing[] = [];
  @State campusName: string = DEFAULT_CAMPUS;
  /** 消息未读数，驱动底部「消息」角标 */
  @State unread: number = 0;
  @StorageProp('dataVersion') @Watch('reload') dataVersion: number = 0;
  @StorageProp('jumpHomeTick') @Watch('onJumpHome') jumpHomeTick: number = 0;
  @StorageProp('campusVersion') @Watch('reloadCampus') campusVersion: number = 0;
  @StorageProp('msgVersion') @Watch('reloadUnread') msgVersion: number = 0;
  /** 离线标记：断网时顶部提示并禁止写操作，缓存照常可读 */
  @StorageProp('offline') offline: boolean = false;
  pathStack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    this.reload();
    this.reloadCampus();
    this.reloadUnread();
    // 数据已上云：启动时拉一次，失败时保留本地缓存并进入离线只读
    CloudStore.syncAll();
  }

  onJumpHome(): void {
    this.currentTab = 0;
  }

  /** 消息未读数：消息新增或已读状态变更后刷新角标。 */
  reloadUnread(): void {
    this.unread = unreadCount(AppStore.get().listMessages());
  }

  reload(): void {
    this.listings = AppStore.get().listListings();
    this.applySearch();
  }

  /** 按当前搜索词过滤商品区（空关键词 = 全量）。 */
  private applySearch(): void {
    this.shown = searchListings(this.listings, this.searchText);
  }

  /** 是否处于搜索态（关键词去空格后非空）。 */
  private hasKeyword(): boolean {
    return this.searchText.trim().length > 0;
  }

  private clearSearch(): void {
    this.searchText = '';
    this.applySearch();
  }

  /** 定位行校名：校园信息页切换校区后同步刷新。 */
  reloadCampus(): void {
    const saved = AppStore.get().getCampus();
    this.campusName = saved.length > 0 ? saved : DEFAULT_CAMPUS;
  }

  private openDetail(id: string): void {
    AppStorage.setOrCreate('detailId', id);
    this.pathStack.pushPath({ name: 'detail' });
  }

  @Builder
  routeMap(name: string) {
    if (name === 'detail') {
      DetailPage({ pathStack: this.pathStack })
    } else if (name === 'publish') {
      PublishPage({ pathStack: this.pathStack })
    } else if (name === 'want') {
      WantPage({ pathStack: this.pathStack })
    } else if (name === 'match') {
      MatchPage({ pathStack: this.pathStack })
    } else if (name === 'favorites') {
      FavoritesPage({ pathStack: this.pathStack })
    } else if (name === 'trade') {
      TradePage({ pathStack: this.pathStack })
    } else if (name === 'campus') {
      CampusPage({ pathStack: this.pathStack })
    } else if (name === 'stats') {
      StatsPage({ pathStack: this.pathStack })
    } else if (name === 'mypublish') {
      MyPublishPage({ pathStack: this.pathStack })
    } else if (name === 'verify') {
      VerifyPage({ pathStack: this.pathStack })
    } else if (name === 'settings') {
      SettingsPage({ pathStack: this.pathStack })
    } else if (name === 'address') {
      AddressPage({ pathStack: this.pathStack })
    } else if (name === 'login') {
      LoginPage({ pathStack: this.pathStack })
    } else if (name === 'register') {
      RegisterPage({ pathStack: this.pathStack })
    }
  }

  @Builder
  locationRow() {
    Row() {
      Row({ space: 4 }) {
        SymbolGlyph($r('sys.symbol.local_fill'))
          .fontSize(16)
          .fontColor([Theme.PRIMARY])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
        Text(this.campusName)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT_MAIN)
        SymbolGlyph($r('sys.symbol.chevron_down'))
          .fontSize(12)
          .fontColor([Theme.TEXT_SUB])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
      .onClick(() => {
        this.pathStack.pushPath({ name: 'campus' });
      })
    }
    .width('100%')
  }

  @Builder
  searchBar() {
    Stack({ alignContent: Alignment.Start }) {
      TextInput({ placeholder: '搜索商品或需求...', text: this.searchText })
        .placeholderColor(Theme.TEXT_WEAK)
        .placeholderFont({ size: 14 })
        .fontSize(14)
        .fontColor(Theme.TEXT_MAIN)
        .caretColor(Theme.PRIMARY)
        .backgroundColor(Color.Transparent)
        .padding({ left: 42, right: 16 })
        .height(40)
        .width('100%')
        .onChange((value: string) => {
          this.searchText = value;
          this.applySearch();
        })
      SymbolGlyph($r('sys.symbol.magnifyingglass'))
        .fontSize(16)
        .fontColor([Theme.TEXT_WEAK])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
        .margin({ left: 16 })
    }
    .width('100%')
    .height(40)
    .backgroundColor(Theme.CARD)
    .borderRadius(Theme.R_PILL)
  }

  @Builder
  banner() {
    Stack({ alignContent: Alignment.End }) {
      Row() {
        Column({ space: 6 }) {
          Text('智能匹配')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(Color.White)
          Text('让校园资源更高效')
            .fontSize(13)
            .fontColor('rgba(255,255,255,0.92)')
        }
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 16 })
      }
      .width('100%')
      .height('100%')
      .alignItems(VerticalAlign.Center)

      Image($r('app.media.banner_robot'))
        .height(106)
        .objectFit(ImageFit.Contain)
        .margin({ right: 8 })
    }
    .width('100%')
    .height(112)
    .borderRadius(Theme.R_BANNER)
    .clip(true)
    .linearGradient({ angle: 90, colors: [[Theme.BANNER_FROM, 0], [Theme.BANNER_TO, 1]] })
    .onClick(() => {
      this.pathStack.pushPath({ name: 'match' });
    })
  }

  @Builder
  entryCard(item: EntryItem) {
    Column({ space: 6 }) {
      Stack() {
        Column()
          .width(40)
          .height(40)
          .borderRadius(12)
          .backgroundColor(item.tint)
        SymbolGlyph(item.icon)
          .fontSize(20)
          .fontColor([item.color])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
      .width(40)
      .height(40)

      Text(item.title)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT_MAIN)
      Text(item.sub)
        .fontSize(11)
        .fontColor(Theme.TEXT_SUB)
    }
    .layoutWeight(1)
    .padding({ top: 14, bottom: 12 })
    .backgroundColor(Theme.CARD)
    .borderRadius(14)
    .shadow({ radius: 16, color: Theme.SHADOW_COLOR, offsetY: 4 })
    .onClick(() => {
      if (item.title === '闲置市场') {
        this.currentTab = 1;
      } else if (item.title === '求购专区') {
        this.pathStack.pushPath({ name: 'want' });
      } else {
        this.pathStack.pushPath({ name: 'match' });
      }
    })
  }

  @Builder
  sectionHeader() {
    Row() {
      Text(this.hasKeyword() ? '搜索结果' : '推荐商品')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.TEXT_MAIN)
      Blank()
      if (this.hasKeyword()) {
        Text('清空')
          .fontSize(12)
          .fontColor(Theme.TEXT_WEAK)
      } else {
        Text('更多')
          .fontSize(12)
          .fontColor(Theme.TEXT_WEAK)
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(12)
          .fontColor([Theme.TEXT_WEAK])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
    }
    .width('100%')
    .onClick(() => {
      if (this.hasKeyword()) {
        this.clearSearch();
      } else {
        this.currentTab = 1;
      }
    })
  }

  /** 搜索无结果空态：告知范围仅商品，并给出一步清空。 */
  @Builder
  searchEmptyBlock() {
    Column({ space: 10 }) {
      SymbolGlyph($r('sys.symbol.magnifyingglass'))
        .fontSize(36)
        .fontColor([Theme.TEXT_WEAK])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      Text('没有找到「' + this.searchText.trim() + '」相关的商品')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT_MAIN)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
      Text('换个关键词试试，或清空搜索看全部')
        .fontSize(12)
        .fontColor(Theme.TEXT_SUB)
      Column() {
        Text('清空搜索')
          .fontSize(14)
          .fontColor(Theme.PRIMARY)
      }
      .width(180)
      .height(40)
      .margin({ top: 6 })
      .borderRadius(Theme.R_PILL)
      .backgroundColor(Theme.PRIMARY_LIGHT)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.clearSearch();
      })
    }
    .width('100%')
    .padding({ top: 32, bottom: 32 })
  }

  @Builder
  homeScroll() {
    Scroll() {
        Column({ space: Theme.SECTION_GAP }) {
          this.locationRow()
          this.searchBar()
          this.banner()

          Row({ space: 10 }) {
            ForEach(ENTRIES, (item: EntryItem) => {
              this.entryCard(item)
            }, (item: EntryItem) => item.title)
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)

          this.sectionHeader()

          if (this.hasKeyword() && this.shown.length === 0) {
            this.searchEmptyBlock()
          } else {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
              ForEach(this.shown, (item: Listing) => {
                Column() {
                  ProductCard({ item: item, onTap: () => { this.openDetail(item.id); } })
                }
                .width('48%')
                .margin({ bottom: 10 })
              }, (item: Listing) => item.id)
            }
            .width('100%')
          }
        }
        .width('100%')
        .padding({ left: Theme.PAGE_GAP, right: Theme.PAGE_GAP, top: 12, bottom: 96 })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
      .edgeEffect(EdgeEffect.Spring)

  }

  build() {
    Navigation(this.pathStack) {
      Column() {
        if (this.offline) {
          Row() {
            Text('离线模式 · 仅可浏览，发布与交易操作已暂停')
              .fontSize(12)
              .fontColor(Theme.ORANGE)
          }
          .width('100%')
          .height(32)
          .justifyContent(FlexAlign.Center)
          .backgroundColor(Theme.ORANGE_LIGHT)
        }
        Stack({ alignContent: Alignment.Bottom }) {
        if (this.currentTab === 0) {
          this.homeScroll()
        } else if (this.currentTab === 1) {
          CategoryTab({
            listings: this.listings,
            onOpen: (id: string) => { this.openDetail(id); },
            onPublish: () => { this.pathStack.pushPath({ name: 'publish' }); }
          })
        } else if (this.currentTab === 3) {
          MessagePage({
            pathStack: this.pathStack,
            onBack: () => { this.currentTab = 0; }
          })
        } else {
          ProfilePage({
            pathStack: this.pathStack,
            onBack: () => { this.currentTab = 0; }
          })
        }
        HomeTabBar({
          current: this.currentTab,
          unread: this.unread,
          onSelect: (index: number) => {
            if (index === 0) {
              this.currentTab = 0;
            } else if (index === 1) {
              this.currentTab = 1;
            } else if (index === 2) {
              this.pathStack.pushPath({ name: 'publish' });
            } else if (index === 3) {
              this.currentTab = 3;
            } else {
              this.currentTab = 4;
            }
          }
        })
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor(Theme.BG)
      }
      .width('100%')
      .height('100%')
    }
    .navDestination(this.routeMap)
    .hideTitleBar(true)
    .mode(NavigationMode.Stack)
    .width('100%')
    .height('100%')
  }
}