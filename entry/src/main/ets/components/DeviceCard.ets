import { DeviceInfo, DeviceType, PowerState, deviceTypeLabel } from '../model/Types';

@Component
export struct DeviceCard {
  @Prop device: DeviceInfo;
  onToggle: (deviceId: string) => void = () => {};
  onTargetChange: (deviceId: string, value: number) => void = () => {};

  build() {
    Column({ space: 10 }) {
      Row() {
        Column({ space: 4 }) {
          Text(this.device.name)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor('#111827')
          Text(`${this.device.room} · ${deviceTypeLabel(this.device.type)}`)
            .fontSize(12)
            .fontColor('#6B7280')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.device.power === PowerState.ON })
          .selectedColor('#2563EB')
          .onChange(() => {
            this.onToggle(this.device.id);
          })
      }
      .width('100%')

      if (this.device.type === DeviceType.ENV_SENSOR || this.device.type === DeviceType.HUMAN_SENSOR) {
        Text(this.sensorText())
          .fontSize(13)
          .fontColor('#374151')
          .width('100%')
      }

      if (this.device.type === DeviceType.AIR_CONDITIONER) {
        Row() {
          Text(`目标 ${this.device.targetValue ?? 26}℃`)
            .fontSize(13)
            .fontColor('#374151')
            .width(72)
          Slider({
            value: this.device.targetValue ?? 26,
            min: 16,
            max: 30,
            step: 1
          })
            .layoutWeight(1)
            .selectedColor('#2563EB')
            .onChange((value: number) => {
              this.onTargetChange(this.device.id, Math.round(value));
            })
        }
        .width('100%')
      }

      Text(this.device.online ? '在线' : '离线')
        .fontSize(11)
        .fontColor(this.device.online ? '#059669' : '#DC2626')
        .width('100%')
    }
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(14)
    .shadow({ radius: 8, color: '#14000000', offsetX: 0, offsetY: 2 })
  }

  private sensorText(): string {
    if (this.device.temperature !== undefined) {
      return `温度 ${this.device.temperature}℃  湿度 ${this.device.humidity ?? 0}%`;
    }
    if (this.device.illuminance !== undefined) {
      return `光照 ${this.device.illuminance} lux`;
    }
    if (this.device.presence !== undefined) {
      return this.device.presence === 1 ? '检测到有人活动' : '当前无人';
    }
    return '暂无传感数据';
  }
}
