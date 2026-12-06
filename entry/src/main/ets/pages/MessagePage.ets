import { promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { Message, MSG_BOOKED, MSG_DONE } from '../model/Message';
import { AppStore } from '../service/AppStore';
import { messageNewestFirst, unreadCount } from '../service/MessageFlow';
import { NavBar } from '../components/NavBar';

/**
 * 消息 —— 底部 tab 第 4 项：交易动态消息列表（发起 / 预约 / 完成）。
 * 参考图未提供该屏，沿用现有列表 + 空态范式；点击消息标记已读并进交易管理。
 */
@Component
export struct MessagePage {
  pathStack: NavPathStack = new NavPathStack();
  onBack: () => void = () => {};
  @State items: Message[] = [];
  @State unread: number = 0;
  @StorageProp('msgVersion') @Watch('reload') msgVersion: number = 0;

  aboutToAppear(): void {
    this.reload();
  }

  reload(): void {
    const all = AppStore.get().listMessages();
    this.items = messageNewestFirst(all);
    this.unread = unreadCount(all);
  }

  private iconOf(kind: string): Resource {
    if (kind === MSG_BOOKED) {
      return $r('sys.symbol.calendar');
    }
    if (kind === MSG_DONE) {
      return $r('sys.symbol.checkmark_circle_fill');
    }
    return $r('sys.symbol.doc_text');
  }

  private tintOf(kind: string): string {
    return kind === MSG_DONE ? Theme.GREEN : (kind === MSG_BOOKED ? Theme.ORANGE : Theme.PRIMARY);
  }

  /** 点击消息：标记已读并进入交易管理。 */
  private openTrade(m: Message): void {
    if (!m.read) {
      AppStore.get().markMessageRead(m.id);
      AppStore.bumpMsg();
    }
    this.pathStack.pushPath({ name: 'trade' });
  }

  private readAll(): void {
    if (this.unread === 0) {
      return;
    }
    AppStore.get().markAllMessagesRead();
    AppStore.bumpMsg();
    this.reload();
    promptAction.showToast({ message: '已全部标为已读', duration: 1200 });
  }

  @Builder
  emptyBlock() {
    Column({ space: 12 }) {
      SymbolGlyph($r('sys.symbol.message'))
        .fontSize(40)
        .fontColor([Theme.TEXT_WEAK])
        .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      Text('还没有消息')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT_MAIN)
      Text('发起交易、预约面交、交易完成都会在这里通知你')
        .fontSize(12)
        .fontColor(Theme.TEXT_SUB)
    }
    .width('100%')
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  // 列表项只读入参、不读 @State，可安全用带参 builder
  @Builder
  messageRow(m: Message) {
    Row({ space: 12 }) {
      Stack() {
        Column()
          .width(40)
          .height(40)
          .borderRadius(12)
          .backgroundColor(Theme.FILL)
        SymbolGlyph(this.iconOf(m.kind))
          .fontSize(20)
          .fontColor([this.tintOf(m.kind)])
          .renderingStrategy(SymbolRenderingStrategy.SINGLE)
      }
      .width(40)
      .height(40)

      Column({ space: 4 }) {
        Row() {
          Text(m.title)
            .fontSize(15)
            .fontWeight(m.read ? FontWeight.Regular : FontWeight.Medium)
            .fontColor(Theme.TEXT_MAIN)
            .layoutWeight(1)
          Text(m.time)
            .fontSize(11)
            .fontColor(Theme.TEXT_WEAK)
        }
        .width('100%')

        Text(m.body)
          .fontSize(13)
          .fontColor(Theme.TEXT_SUB)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (!m.read) {
        Column()
          .width(8)
          .height(8)
          .borderRadius(4)
          .backgroundColor(Theme.FAV_RED)
      }
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 12, bottom: 12 })
    .backgroundColor(Theme.CARD)
    .borderRadius(Theme.R_CARD)
    .onClick(() => {
      this.openTrade(m);
    })
  }

  build() {
    Column() {
      NavBar({
        title: '消息',
        onBack: () => { this.onBack(); },
        rightText: this.unread > 0 ? '全部已读' : '',
        onRight: () => { this.readAll(); }
      })

      if (this.items.length === 0) {
        this.emptyBlock()
      } else {
        Scroll() {
          Column({ space: 10 }) {
            ForEach(this.items, (m: Message) => {
              this.messageRow(m)
            }, (m: Message) => m.id + '|' + (m.read ? 'r' : 'u'))
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 96 })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
  }
}
