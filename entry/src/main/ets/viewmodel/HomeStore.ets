import { common } from '@kit.AbilityKit';
import { StateRepository } from '../data/StateRepository';
import { MockDataSource } from '../mock/MockDataSource';
import { RuleEngine } from '../engine/RuleEngine';
import {
  ActionType,
  CompareOp,
  DeviceInfo,
  DeviceType,
  LogLevel,
  PersistedState,
  PowerState,
  AutomationRule,
  RuleLog
} from '../model/Types';

export class HomeStore {
  private static instance: HomeStore | null = null;
  private repository: StateRepository = new StateRepository();
  private mockDataSource: MockDataSource = new MockDataSource();
  private engine: RuleEngine | null = null;
  private devices: DeviceInfo[] = [];
  private rules: AutomationRule[] = [];
  private logs: RuleLog[] = [];
  private ready: boolean = false;
  private simulationStarted: boolean = false;

  static getInstance(): HomeStore {
    if (HomeStore.instance === null) {
      HomeStore.instance = new HomeStore();
    }
    return HomeStore.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.ready) {
      return;
    }
    // 先写入默认数据，保证界面首次刷新就有内容
    this.seedData();
    this.engine = new RuleEngine(this.devices, this.rules, this.logs);
    this.ready = true;
    try {
      await this.repository.init(context);
      const saved = await this.repository.load();
      if (saved !== null && saved.version === 1 && saved.devices.length > 0) {
        this.devices = saved.devices;
        this.rules = saved.rules;
        this.logs = saved.logs;
        this.engine = new RuleEngine(this.devices, this.rules, this.logs);
      } else {
        await this.persist();
      }
    } catch (error) {
      // 持久化不可用时保留默认数据，保证应用可继续运行
    }
  }

  startSimulation(): void {
    if (!this.ready || this.simulationStarted) {
      return;
    }
    this.simulationStarted = true;
    this.mockDataSource.start(3000, () => {
      this.tick();
    });
  }

  getDevices(): DeviceInfo[] {
    return this.devices;
  }

  getRules(): AutomationRule[] {
    return this.rules;
  }

  getLogs(): RuleLog[] {
    return this.logs;
  }

  async toggleDevice(deviceId: string): Promise<void> {
    const device = this.devices.find((item: DeviceInfo) => item.id === deviceId);
    if (device === undefined) {
      return;
    }
    device.power = device.power === PowerState.ON ? PowerState.OFF : PowerState.ON;
    device.updatedAt = Date.now();
    this.appendManualLog(device);
    await this.persist();
  }

  async setTargetValue(deviceId: string, value: number): Promise<void> {
    const device = this.devices.find((item: DeviceInfo) => item.id === deviceId);
    if (device === undefined || !Number.isFinite(value)) {
      return;
    }
    device.targetValue = value;
    device.updatedAt = Date.now();
    await this.persist();
  }

  async setRuleEnabled(ruleId: string, enabled: boolean): Promise<void> {
    const rule = this.rules.find((item: AutomationRule) => item.id === ruleId);
    if (rule === undefined) {
      return;
    }
    rule.enabled = enabled;
    await this.persist();
  }

  async saveRule(rule: AutomationRule): Promise<void> {
    const index = this.rules.findIndex((item: AutomationRule) => item.id === rule.id);
    if (index >= 0) {
      this.rules[index] = rule;
    } else {
      this.rules.push(rule);
    }
    await this.persist();
  }

  async deleteRule(ruleId: string): Promise<void> {
    const index = this.rules.findIndex((item: AutomationRule) => item.id === ruleId);
    if (index >= 0) {
      this.rules.splice(index, 1);
      await this.persist();
    }
  }

  async clearLogs(): Promise<void> {
    this.logs = [];
    if (this.engine !== null) {
      this.engine = new RuleEngine(this.devices, this.rules, this.logs);
    }
    await this.persist();
  }

  private async tick(): Promise<void> {
    if (this.engine === null) {
      return;
    }
    const now = Date.now();
    const samples = this.mockDataSource.nextSamples();
    for (const sample of samples) {
      this.engine.applySensorValue(sample.deviceId, sample.metric, sample.value, now);
    }
    this.engine.evaluate(now);
    await this.persist();
  }

  private appendManualLog(device: DeviceInfo): void {
    const log: RuleLog = {
      id: `manual_${Date.now()}_${Math.floor(Math.random() * 1000)}`,
      time: Date.now(),
      ruleId: 'manual',
      ruleName: '手动控制',
      level: LogLevel.INFO,
      message: `${device.name}已手动${device.power === PowerState.ON ? '开启' : '关闭'}`
    };
    this.logs.unshift(log);
    if (this.logs.length > 200) {
      this.logs.splice(200, this.logs.length - 200);
    }
  }

  private async persist(): Promise<void> {
    if (!this.ready) {
      return;
    }
    const state: PersistedState = {
      version: 1,
      devices: this.devices,
      rules: this.rules,
      logs: this.logs,
      updatedAt: Date.now()
    };
    await this.repository.save(state);
  }

  private seedData(): void {
    const now = Date.now();
    this.devices = [
      {
        id: 'sensor_env',
        name: '温湿度传感器',
        room: '客厅',
        type: DeviceType.ENV_SENSOR,
        online: true,
        power: PowerState.ON,
        temperature: 27.2,
        humidity: 56,
        updatedAt: now
      },
      {
        id: 'sensor_light',
        name: '光照传感器',
        room: '客厅',
        type: DeviceType.ENV_SENSOR,
        online: true,
        power: PowerState.ON,
        illuminance: 420,
        updatedAt: now
      },
      {
        id: 'sensor_presence',
        name: '人体传感器',
        room: '客厅',
        type: DeviceType.HUMAN_SENSOR,
        online: true,
        power: PowerState.ON,
        presence: 1,
        updatedAt: now
      },
      {
        id: 'ac_living',
        name: '客厅空调',
        room: '客厅',
        type: DeviceType.AIR_CONDITIONER,
        online: true,
        power: PowerState.OFF,
        targetValue: 26,
        updatedAt: now
      },
      {
        id: 'light_living',
        name: '客厅主灯',
        room: '客厅',
        type: DeviceType.LIGHT,
        online: true,
        power: PowerState.OFF,
        updatedAt: now
      },
      {
        id: 'curtain_living',
        name: '客厅窗帘',
        room: '客厅',
        type: DeviceType.CURTAIN,
        online: true,
        power: PowerState.OFF,
        updatedAt: now
      }
    ];

    this.rules = [
      {
        id: 'rule_cool',
        name: '高温自动制冷',
        description: '客厅温度高于28℃时开启空调并设置为26℃。',
        enabled: true,
        conditions: [
          { deviceId: 'sensor_env', metric: 'temperature', operator: CompareOp.GT, threshold: 28 }
        ],
        actions: [
          { deviceId: 'ac_living', type: ActionType.SET_POWER, value: PowerState.ON },
          { deviceId: 'ac_living', type: ActionType.SET_TARGET_VALUE, value: '26' }
        ],
        cooldownSec: 30,
        lastTriggeredAt: 0,
        triggerCount: 0,
        createdAt: now
      },
      {
        id: 'rule_dark_light',
        name: '暗光有人开灯',
        description: '光照低于300lux且检测到有人时打开客厅主灯。',
        enabled: true,
        conditions: [
          { deviceId: 'sensor_light', metric: 'illuminance', operator: CompareOp.LT, threshold: 300 },
          { deviceId: 'sensor_presence', metric: 'presence', operator: CompareOp.EQ, threshold: 1 }
        ],
        actions: [
          { deviceId: 'light_living', type: ActionType.SET_POWER, value: PowerState.ON }
        ],
        cooldownSec: 20,
        lastTriggeredAt: 0,
        triggerCount: 0,
        createdAt: now
      },
      {
        id: 'rule_cold_off',
        name: '低温关闭空调',
        description: '温度低于24℃时关闭空调，避免持续制冷。',
        enabled: true,
        conditions: [
          { deviceId: 'sensor_env', metric: 'temperature', operator: CompareOp.LT, threshold: 24 }
        ],
        actions: [
          { deviceId: 'ac_living', type: ActionType.SET_POWER, value: PowerState.OFF }
        ],
        cooldownSec: 30,
        lastTriggeredAt: 0,
        triggerCount: 0,
        createdAt: now
      }
    ];

    this.logs = [
      {
        id: `log_init_${now}`,
        time: now,
        ruleId: 'system',
        ruleName: '系统启动',
        level: LogLevel.INFO,
        message: '已加载默认设备、规则和Mock传感器数据'
      }
    ];
  }
}
