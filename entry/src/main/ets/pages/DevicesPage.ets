import { router } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { HomeStore } from '../viewmodel/HomeStore';
import { DeviceCard } from '../components/DeviceCard';
import { DeviceInfo } from '../model/Types';

@Entry
@Component
struct DevicesPage {
  @State devices: DeviceInfo[] = [];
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
    this.devices = HomeStore.getInstance().getDevices().slice();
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
        Text('设备状态与控制')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Blank().width(56)
      }
      .width('100%')

      List({ space: 12 }) {
        ForEach(this.devices, (device: DeviceInfo) => {
          ListItem() {
            DeviceCard({
              device,
              onToggle: (id: string) => {
                HomeStore.getInstance().toggleDevice(id).then(() => this.refresh());
              },
              onTargetChange: (id: string, value: number) => {
                HomeStore.getInstance().setTargetValue(id, value).then(() => this.refresh());
              }
            })
          }
        }, (device: DeviceInfo) => device.id)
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
