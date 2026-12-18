import { router } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { HomeStore } from '../viewmodel/HomeStore';
import { DeviceCard } from '../components/DeviceCard';
import { DeviceInfo, LogLevel, RuleLog } from '../model/Types';

function formatTime(time: number): string {
  const date = new Date(time);
  const hour = date.getHours().toString().padStart(2, '0');
  const minute = date.getMinutes().toString().padStart(2, '0');
  const second = date.getSeconds().toString().padStart(2, '0');
  return `${hour}:${minute}:${second}`;
}

@Entry
@Component
struct Index {
  @State devices: DeviceInfo[] = [];
  @State logs: RuleLog[] = [];
  @State deviceCount: number = 0;
  @State onlineCount: number = 0;
  @State ruleCount: number = 0;
  private timerId: number = -1;

  aboutToAppear(): void {
    const context = getContext(this) as common.Context;
    HomeStore.getInstance().init(context).then(() => {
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
    const store = HomeStore.getInstance();
    this.devices = store.getDevices().slice(0, 3);
    this.logs = store.getLogs().slice(0, 5);
    this.deviceCount = store.getDevices().length;
    this.onlineCount = store.getDevices().filter((item: DeviceInfo) => item.online).length;
    this.ruleCount = store.getRules().filter((item) => item.enabled).length;
  }

  build() {
    Column() {
      Scroll() {
        Column({ space: 16 }) {
          this.Header()
          this.Stats()
          this.NavigationButtons()
          this.DevicePreview()
          this.RecentLogs()
        }
        .width('100%')
        .padding(18)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F3F4F6')
  }

  @Builder
  Header() {
    Column({ space: 6 }) {
      Text('智居规则中枢')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor('#111827')
      Text('智能家居规则编排与交互仿真系统')
        .fontSize(13)
        .fontColor('#6B7280')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }

  @Builder
  Stats() {
    Row({ space: 10 }) {
      this.StatCard('设备', `${this.onlineCount}/${this.deviceCount}`, '在线')
      this.StatCard('启用规则', `${this.ruleCount}`, '条')
      this.StatCard('仿真周期', '3s', 'Mock刷新')
    }
    .width('100%')
  }

  @Builder
  StatCard(title: string, value: string, unit: string) {
    Column({ space: 6 }) {
      Text(title)
        .fontSize(12)
        .fontColor('#6B7280')
      Row({ space: 3 }) {
        Text(value)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1D4ED8')
        Text(unit)
          .fontSize(11)
          .fontColor('#6B7280')
      }
    }
    .layoutWeight(1)
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(14)
  }

  @Builder
  NavigationButtons() {
    Row({ space: 10 }) {
      Button('设备控制')
        .layoutWeight(1)
        .backgroundColor('#2563EB')
        .onClick(() => router.pushUrl({ url: 'pages/DevicesPage' }))
      Button('规则编排')
        .layoutWeight(1)
        .backgroundColor('#0F766E')
        .onClick(() => router.pushUrl({ url: 'pages/RulesPage' }))
      Button('执行日志')
        .layoutWeight(1)
        .backgroundColor('#4B5563')
        .onClick(() => router.pushUrl({ url: 'pages/LogsPage' }))
    }
    .width('100%')
  }

  @Builder
  DevicePreview() {
    Column({ space: 10 }) {
      Row() {
        Text('常用设备')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
        Text('全部')
          .fontSize(13)
          .fontColor('#2563EB')
          .onClick(() => router.pushUrl({ url: 'pages/DevicesPage' }))
      }
      .width('100%')

      ForEach(this.devices, (device: DeviceInfo) => {
        DeviceCard({
          device,
          onToggle: (id: string) => {
            HomeStore.getInstance().toggleDevice(id).then(() => this.refresh());
          },
          onTargetChange: (id: string, value: number) => {
            HomeStore.getInstance().setTargetValue(id, value).then(() => this.refresh());
          }
        })
      }, (device: DeviceInfo) => device.id)
    }
    .width('100%')
  }

  @Builder
  RecentLogs() {
    Column({ space: 8 }) {
      Row() {
        Text('最近规则执行')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
        Text('更多')
          .fontSize(13)
          .fontColor('#2563EB')
          .onClick(() => router.pushUrl({ url: 'pages/LogsPage' }))
      }
      .width('100%')

      if (this.logs.length === 0) {
        Text('暂无日志，等待Mock传感器触发规则。')
          .fontSize(13)
          .fontColor('#6B7280')
          .width('100%')
          .padding(14)
          .backgroundColor(Color.White)
          .borderRadius(12)
      } else {
        ForEach(this.logs, (log: RuleLog) => {
          Row({ space: 10 }) {
            Text(formatTime(log.time))
              .fontSize(11)
              .fontColor('#6B7280')
              .width(64)
            Column({ space: 3 }) {
              Text(log.ruleName)
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor('#111827')
              Text(log.message)
                .fontSize(12)
                .fontColor('#4B5563')
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .padding(12)
          .backgroundColor(Color.White)
          .borderRadius(12)
        }, (log: RuleLog) => log.id)
      }
    }
    .width('100%')
  }
}
