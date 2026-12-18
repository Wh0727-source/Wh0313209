import {
  ActionType,
  CompareOp,
  DeviceInfo,
  LogLevel,
  PowerState,
  RuleAction,
  AutomationRule,
  RuleCondition,
  RuleLog
} from '../model/Types';

interface ValidationResult {
  ok: boolean;
  message: string;
}

interface ActionResult {
  success: boolean;
  message: string;
}

export class RuleEngine {
  private devices: DeviceInfo[];
  private rules: AutomationRule[];
  private logs: RuleLog[];
  private chainDepth: number = 0;
  private logSeq: number = 0;
  private readonly maxLogs: number = 200;
  private readonly maxChainDepth: number = 8;

  constructor(devices: DeviceInfo[], rules: AutomationRule[], logs: RuleLog[]) {
    this.devices = devices;
    this.rules = rules;
    this.logs = logs;
  }

  evaluate(now: number): RuleLog[] {
    const produced: RuleLog[] = [];
    if (this.chainDepth >= this.maxChainDepth) {
      produced.push(this.addLog(LogLevel.ERROR, 'engine', '规则引擎', '规则联动层级超过最大深度，已中止本次执行', now));
      return produced;
    }

    this.chainDepth += 1;
    try {
      for (const rule of this.rules) {
        if (!rule.enabled) {
          continue;
        }
        if (rule.lastTriggeredAt > 0 && now - rule.lastTriggeredAt < rule.cooldownSec * 1000) {
          continue;
        }

        const validation = this.validateRule(rule);
        if (!validation.ok) {
          rule.lastTriggeredAt = now;
          produced.push(this.addLog(LogLevel.ERROR, rule.id, rule.name, validation.message, now));
          continue;
        }

        if (this.matchAllConditions(rule.conditions)) {
          const actionResult = this.executeActions(rule.actions, now);
          rule.lastTriggeredAt = now;
          if (actionResult.success) {
            rule.triggerCount += 1;
            produced.push(this.addLog(LogLevel.SUCCESS, rule.id, rule.name, actionResult.message, now));
          } else {
            produced.push(this.addLog(LogLevel.WARN, rule.id, rule.name, actionResult.message, now));
          }
        }
      }
    } finally {
      this.chainDepth -= 1;
    }
    return produced;
  }

  applySensorValue(deviceId: string, metric: string, value: number, now: number): void {
    const device = this.findDevice(deviceId);
    if (device === undefined) {
      return;
    }
    if (metric === 'temperature') {
      device.temperature = value;
    } else if (metric === 'humidity') {
      device.humidity = value;
    } else if (metric === 'illuminance') {
      device.illuminance = value;
    } else if (metric === 'presence') {
      device.presence = value;
    }
    device.updatedAt = now;
  }

  private matchAllConditions(conditions: RuleCondition[]): boolean {
    for (const condition of conditions) {
      const device = this.findDevice(condition.deviceId);
      if (device === undefined || !device.online) {
        return false;
      }
      const actual = this.readMetric(device, condition.metric);
      if (actual === undefined) {
        return false;
      }
      if (!this.compare(actual, condition.operator, condition.threshold)) {
        return false;
      }
    }
    return true;
  }

  private executeActions(actions: RuleAction[], now: number): ActionResult {
    if (actions.length === 0) {
      const emptyResult: ActionResult = { success: false, message: '规则条件成立，但未配置执行动作' };
      return emptyResult;
    }

    const messages: string[] = [];
    let hasError = false;
    for (const action of actions) {
      if (action.type === ActionType.NOTIFY) {
        messages.push(action.value);
        continue;
      }

      const target = this.findDevice(action.deviceId);
      if (target === undefined) {
        hasError = true;
        messages.push(`目标设备 ${action.deviceId} 不存在`);
        continue;
      }
      if (!target.online) {
        hasError = true;
        messages.push(`${target.name} 离线，指令未送达`);
        continue;
      }

      if (action.type === ActionType.SET_POWER) {
        target.power = action.value === PowerState.ON ? PowerState.ON : PowerState.OFF;
        target.updatedAt = now;
        messages.push(`${target.name}已${target.power === PowerState.ON ? '开启' : '关闭'}`);
      } else if (action.type === ActionType.SET_TARGET_VALUE) {
        const targetValue = Number(action.value);
        if (!Number.isFinite(targetValue)) {
          hasError = true;
          messages.push(`${target.name}的目标值无效：${action.value}`);
          continue;
        }
        target.targetValue = targetValue;
        target.updatedAt = now;
        messages.push(`${target.name}目标值设置为${targetValue}`);
      }
    }

    const result: ActionResult = { success: !hasError, message: messages.join('；') };
    return result;
  }

  private validateRule(rule: AutomationRule): ValidationResult {
    if (rule.conditions.length === 0) {
      const invalidResult: ValidationResult = { ok: false, message: '规则未配置触发条件' };
      return invalidResult;
    }
    for (const condition of rule.conditions) {
      const device = this.findDevice(condition.deviceId);
      if (device === undefined) {
        const missingResult: ValidationResult = { ok: false, message: `触发设备不存在：${condition.deviceId}` };
        return missingResult;
      }
      if (!device.online) {
        const offlineResult: ValidationResult = { ok: false, message: `${device.name}离线，无法读取${condition.metric}` };
        return offlineResult;
      }
      if (!Number.isFinite(condition.threshold)) {
        const thresholdResult: ValidationResult = { ok: false, message: `规则阈值无效：${condition.threshold}` };
        return thresholdResult;
      }
      if (this.readMetric(device, condition.metric) === undefined) {
        const metricResult: ValidationResult = { ok: false, message: `${device.name}不支持指标${condition.metric}` };
        return metricResult;
      }
    }

    for (const action of rule.actions) {
      if (action.type !== ActionType.NOTIFY) {
        const target = this.findDevice(action.deviceId);
        if (target === undefined) {
          const actionMissing: ValidationResult = { ok: false, message: `执行设备不存在：${action.deviceId}` };
          return actionMissing;
        }
      }
    }
    const passResult: ValidationResult = { ok: true, message: '校验通过' };
    return passResult;
  }

  private compare(actual: number, op: CompareOp, threshold: number): boolean {
    if (op === CompareOp.GT) {
      return actual > threshold;
    }
    if (op === CompareOp.GTE) {
      return actual >= threshold;
    }
    if (op === CompareOp.LT) {
      return actual < threshold;
    }
    if (op === CompareOp.LTE) {
      return actual <= threshold;
    }
    return actual === threshold;
  }

  private readMetric(device: DeviceInfo, metric: string): number | undefined {
    if (metric === 'temperature') {
      return device.temperature;
    }
    if (metric === 'humidity') {
      return device.humidity;
    }
    if (metric === 'illuminance') {
      return device.illuminance;
    }
    if (metric === 'presence') {
      return device.presence;
    }
    if (metric === 'targetValue') {
      return device.targetValue;
    }
    return undefined;
  }

  private findDevice(deviceId: string): DeviceInfo | undefined {
    return this.devices.find((item: DeviceInfo) => item.id === deviceId);
  }

  private addLog(level: LogLevel, ruleId: string, ruleName: string, message: string, now: number): RuleLog {
    const log: RuleLog = {
      id: `log_${now}_${this.logSeq++}`,
      time: now,
      ruleId,
      ruleName,
      level,
      message
    };
    this.logs.unshift(log);
    if (this.logs.length > this.maxLogs) {
      this.logs.splice(this.maxLogs, this.logs.length - this.maxLogs);
    }
    return log;
  }
}