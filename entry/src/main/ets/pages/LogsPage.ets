import { router } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { HomeStore } from '../viewmodel/HomeStore';
import { LogLevel, RuleLog } from '../model/Types';

function formatDateTime(time: number): string {
  const date = new Date(time);
  const month = (date.getMonth() + 1).toString().padStart(2, '0');
  const day = date.getDate().toString().padStart(2, '0');
  const hour = date.getHours().toString().padStart(2, '0');
  const minute = date.getMinutes().toString().padStart(2, '0');
  const second = date.getSeconds().toString().padStart(2, '0');
  return `${month}-${day} ${hour}:${minute}:${second}`;
}

@Entry
@Component
struct LogsPage {
  @State logs: RuleLog[] = [];
  private timerId: number = -1;

  aboutToAppear(): void {
    HomeStore.getInstance().init(getContext(this) as common.Context).then(() => {
      HomeStore.getInstance().startSimulation();
      this.refresh();
    }).catch(() => {
      this.refresh();
    });
    this.refresh();
    this.timerId = setInterval(() => this.refresh(), 1000);
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
    }
  }

  refresh(): void {
    this.logs = HomeStore.getInstance().getLogs().slice();
  }

  private levelColor(level: LogLevel): string {
    if (level === LogLevel.SUCCESS) {
      return '#059669';
    }
    if (level === LogLevel.WARN) {
      return '#D97706';
    }
    if (level === LogLevel.ERROR) {
      return '#DC2626';
    }
    return '#2563EB';
  }

  build() {
    Column({ space: 14 }) {
      Row() {
        Button('返回')
          .fontSize(13)
          .height(34)
          .backgroundColor('#E5E7EB')
          .fontColor('#111827')
          .onClick(() => router.back())
        Text('规则执行日志')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Button('清空')
          .fontSize(13)
          .height(34)
          .backgroundColor('#FEE2E2')
          .fontColor('#DC2626')
          .onClick(() => {
            HomeStore.getInstance().clearLogs().then(() => this.refresh());
          })
      }
      .width('100%')

      List({ space: 10 }) {
        ForEach(this.logs, (log: RuleLog) => {
          ListItem() {
            Column({ space: 6 }) {
              Row() {
                Text(log.ruleName)
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#111827')
                  .layoutWeight(1)
                Text(log.level)
                  .fontSize(11)
                  .fontColor(this.levelColor(log.level))
              }
              .width('100%')
              Text(log.message)
                .fontSize(13)
                .fontColor('#374151')
                .width('100%')
              Text(formatDateTime(log.time))
                .fontSize(11)
                .fontColor('#9CA3AF')
                .width('100%')
            }
            .padding(13)
            .backgroundColor(Color.White)
            .borderRadius(13)
          }
        }, (log: RuleLog) => log.id)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding(18)
    .backgroundColor('#F3F4F6')
  }
}
