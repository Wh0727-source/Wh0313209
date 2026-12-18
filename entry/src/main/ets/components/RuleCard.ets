import {
  ActionType,
  AutomationRule,
  RuleAction,
  RuleCondition,
  metricLabel,
  operatorLabel
} from '../model/Types';

@Component
export struct RuleCard {
  @Prop rule: AutomationRule;
  onToggle: (ruleId: string, enabled: boolean) => void = () => {};
  onEdit: (ruleId: string) => void = () => {};
  onDelete: (ruleId: string) => void = () => {};

  build() {
    Column({ space: 10 }) {
      Row() {
        Column({ space: 4 }) {
          Text(this.rule.name)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor('#111827')
          Text(this.rule.description)
            .fontSize(12)
            .fontColor('#6B7280')
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.rule.enabled })
          .selectedColor('#2563EB')
          .onChange((enabled: boolean) => {
            this.onToggle(this.rule.id, enabled);
          })
      }
      .width('100%')

      Text(`如果：${this.conditionsText()}`)
        .fontSize(13)
        .fontColor('#1F2937')
        .width('100%')
      Text(`则执行：${this.actionsText()}`)
        .fontSize(13)
        .fontColor('#1D4ED8')
        .width('100%')
      Text(`冷却 ${this.rule.cooldownSec} 秒 · 已触发 ${this.rule.triggerCount} 次`)
        .fontSize(11)
        .fontColor('#6B7280')
        .width('100%')

      Row({ space: 10 }) {
        Button('编辑')
          .fontSize(12)
          .height(30)
          .backgroundColor('#EFF6FF')
          .fontColor('#1D4ED8')
          .onClick(() => this.onEdit(this.rule.id))
        Button('删除')
          .fontSize(12)
          .height(30)
          .backgroundColor('#FEF2F2')
          .fontColor('#DC2626')
          .onClick(() => this.onDelete(this.rule.id))
      }
      .width('100%')
    }
    .padding(14)
    .backgroundColor(Color.White)
    .borderRadius(14)
    .shadow({ radius: 8, color: '#14000000', offsetX: 0, offsetY: 2 })
  }

  private conditionsText(): string {
    return this.rule.conditions.map((condition: RuleCondition) => {
      return `${metricLabel(condition.metric)} ${operatorLabel(condition.operator)} ${condition.threshold}`;
    }).join(' 且 ');
  }

  private actionsText(): string {
    return this.rule.actions.map((action: RuleAction) => {
      if (action.type === ActionType.SET_POWER) {
        return `${action.deviceId} ${action.value === 'ON' ? '开启' : '关闭'}`;
      }
      if (action.type === ActionType.SET_TARGET_VALUE) {
        return `${action.deviceId} 目标值 ${action.value}`;
      }
      return action.value;
    }).join('；');
  }
}
