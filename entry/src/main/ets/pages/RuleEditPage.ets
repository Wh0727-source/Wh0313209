import { router } from '@kit.ArkUI';
import { HomeStore } from '../viewmodel/HomeStore';
import {
  ActionType,
  CompareOp,
  AutomationRule,
  PowerState,
  RuleAction,
  RuleCondition
} from '../model/Types';

interface MetricOption {
  deviceId: string;
  metric: string;
  label: string;
}

interface OperatorOption {
  value: CompareOp;
  label: string;
}

interface ActionOption {
  deviceId: string;
  type: ActionType;
  value: string;
  label: string;
}

interface EditParams {
  ruleId?: string;
}

@Entry
@Component
struct RuleEditPage {
  @State ruleId: string = '';
  @State name: string = '';
  @State thresholdText: string = '28';
  @State metricIndex: number = 0;
  @State operatorIndex: number = 0;
  @State actionIndex: number = 0;
  @State errorMessage: string = '';

  private metricOptions: MetricOption[] = [
    { deviceId: 'sensor_env', metric: 'temperature', label: '客厅温度' },
    { deviceId: 'sensor_env', metric: 'humidity', label: '客厅湿度' },
    { deviceId: 'sensor_light', metric: 'illuminance', label: '客厅光照' },
    { deviceId: 'sensor_presence', metric: 'presence', label: '人体存在状态' }
  ];

  private operatorOptions: OperatorOption[] = [
    { value: CompareOp.GT, label: '大于' },
    { value: CompareOp.GTE, label: '大于等于' },
    { value: CompareOp.LT, label: '小于' },
    { value: CompareOp.LTE, label: '小于等于' },
    { value: CompareOp.EQ, label: '等于' }
  ];

  private actionOptions: ActionOption[] = [
    { deviceId: 'ac_living', type: ActionType.SET_POWER, value: PowerState.ON, label: '打开客厅空调' },
    { deviceId: 'ac_living', type: ActionType.SET_POWER, value: PowerState.OFF, label: '关闭客厅空调' },
    { deviceId: 'light_living', type: ActionType.SET_POWER, value: PowerState.ON, label: '打开客厅主灯' },
    { deviceId: 'light_living', type: ActionType.SET_POWER, value: PowerState.OFF, label: '关闭客厅主灯' },
    { deviceId: 'curtain_living', type: ActionType.SET_POWER, value: PowerState.ON, label: '打开客厅窗帘' },
    { deviceId: 'curtain_living', type: ActionType.SET_POWER, value: PowerState.OFF, label: '关闭客厅窗帘' }
  ];

  aboutToAppear(): void {
    const params = router.getParams() as EditParams;
    if (params !== null && params.ruleId !== undefined && params.ruleId.length > 0) {
      this.ruleId = params.ruleId;
      const existing = HomeStore.getInstance().getRules().find((item: AutomationRule) => item.id === this.ruleId);
      if (existing !== undefined) {
        this.name = existing.name;
        if (existing.conditions.length > 0) {
          const condition = existing.conditions[0];
          this.thresholdText = `${condition.threshold}`;
          this.metricIndex = this.findMetricIndex(condition);
          this.operatorIndex = this.findOperatorIndex(condition.operator);
        }
        if (existing.actions.length > 0) {
          this.actionIndex = this.findActionIndex(existing.actions[0]);
        }
      }
    }
  }

  private findMetricIndex(condition: RuleCondition): number {
    const index = this.metricOptions.findIndex((item: MetricOption) => {
      return item.deviceId === condition.deviceId && item.metric === condition.metric;
    });
    return index >= 0 ? index : 0;
  }

  private findOperatorIndex(op: CompareOp): number {
    const index = this.operatorOptions.findIndex((item: OperatorOption) => item.value === op);
    return index >= 0 ? index : 0;
  }

  private findActionIndex(action: RuleAction): number {
    const index = this.actionOptions.findIndex((item: ActionOption) => {
      return item.deviceId === action.deviceId && item.type === action.type && item.value === action.value;
    });
    return index >= 0 ? index : 0;
  }

  private metricSelectOptions(): SelectOption[] {
    return this.metricOptions.map((item: MetricOption): SelectOption => {
      const option: SelectOption = { value: item.label };
      return option;
    });
  }

  private operatorSelectOptions(): SelectOption[] {
    return this.operatorOptions.map((item: OperatorOption): SelectOption => {
      const option: SelectOption = { value: item.label };
      return option;
    });
  }

  private actionSelectOptions(): SelectOption[] {
    return this.actionOptions.map((item: ActionOption): SelectOption => {
      const option: SelectOption = { value: item.label };
      return option;
    });
  }

  private async save(): Promise<void> {
    if (this.name.trim().length === 0) {
      this.errorMessage = '请填写规则名称';
      return;
    }
    const threshold = Number(this.thresholdText);
    if (!Number.isFinite(threshold)) {
      this.errorMessage = '阈值必须是数字';
      return;
    }

    const metric = this.metricOptions[this.metricIndex];
    const operator = this.operatorOptions[this.operatorIndex];
    const action = this.actionOptions[this.actionIndex];
    const now = Date.now();
    const existing = this.ruleId.length > 0
      ? HomeStore.getInstance().getRules().find((item: AutomationRule) => item.id === this.ruleId)
      : undefined;

    const rule: AutomationRule = {
      id: this.ruleId.length > 0 ? this.ruleId : `rule_${now}`,
      name: this.name.trim(),
      description: `当${metric.label}${operator.label}${threshold}时，${action.label}。`,
      enabled: existing !== undefined ? existing.enabled : true,
      conditions: [
        {
          deviceId: metric.deviceId,
          metric: metric.metric,
          operator: operator.value,
          threshold
        }
      ],
      actions: [
        {
          deviceId: action.deviceId,
          type: action.type,
          value: action.value
        }
      ],
      cooldownSec: existing !== undefined ? existing.cooldownSec : 20,
      lastTriggeredAt: existing !== undefined ? existing.lastTriggeredAt : 0,
      triggerCount: existing !== undefined ? existing.triggerCount : 0,
      createdAt: existing !== undefined ? existing.createdAt : now
    };

    await HomeStore.getInstance().saveRule(rule);
    router.back();
  }

  build() {
    Column({ space: 16 }) {
      Row() {
        Button('返回')
          .fontSize(13)
          .height(34)
          .backgroundColor('#E5E7EB')
          .fontColor('#111827')
          .onClick(() => router.back())
        Text(this.ruleId.length > 0 ? '编辑规则' : '新建规则')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        Blank().width(56)
      }
      .width('100%')

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 8 }) {
            Text('规则名称')
              .fontSize(13)
              .fontColor('#374151')
            TextInput({ text: this.name, placeholder: '例如：高温自动制冷' })
              .height(44)
              .onChange((value: string) => {
                this.name = value;
              })
          }
          .width('100%')
          .padding(13)
          .backgroundColor(Color.White)
          .borderRadius(13)

          Column({ space: 8 }) {
            Text('触发指标')
              .fontSize(13)
              .fontColor('#374151')
            Select(this.metricSelectOptions())
              .selected(this.metricIndex)
              .value(this.metricOptions[this.metricIndex].label)
              .width('100%')
              .onSelect((index: number) => {
                this.metricIndex = index;
              })
          }
          .width('100%')
          .padding(13)
          .backgroundColor(Color.White)
          .borderRadius(13)

          Row({ space: 10 }) {
            Column({ space: 8 }) {
              Text('判断方式')
                .fontSize(13)
                .fontColor('#374151')
              Select(this.operatorSelectOptions())
                .selected(this.operatorIndex)
                .value(this.operatorOptions[this.operatorIndex].label)
                .width('100%')
                .onSelect((index: number) => {
                  this.operatorIndex = index;
                })
            }
            .layoutWeight(1)
            .padding(13)
            .backgroundColor(Color.White)
            .borderRadius(13)

            Column({ space: 8 }) {
              Text('阈值')
                .fontSize(13)
                .fontColor('#374151')
              TextInput({ text: this.thresholdText })
                .type(InputType.Number)
                .height(44)
                .onChange((value: string) => {
                  this.thresholdText = value;
                })
            }
            .layoutWeight(1)
            .padding(13)
            .backgroundColor(Color.White)
            .borderRadius(13)
          }
          .width('100%')

          Column({ space: 8 }) {
            Text('执行动作')
              .fontSize(13)
              .fontColor('#374151')
            Select(this.actionSelectOptions())
              .selected(this.actionIndex)
              .value(this.actionOptions[this.actionIndex].label)
              .width('100%')
              .onSelect((index: number) => {
                this.actionIndex = index;
              })
          }
          .width('100%')
          .padding(13)
          .backgroundColor(Color.White)
          .borderRadius(13)

          if (this.errorMessage.length > 0) {
            Text(this.errorMessage)
              .fontSize(13)
              .fontColor('#DC2626')
              .width('100%')
          }

          Button('保存规则')
            .width('100%')
            .height(46)
            .backgroundColor('#0F766E')
            .onClick(() => {
              this.save();
            })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .padding(18)
    .backgroundColor('#F3F4F6')
  }
}
