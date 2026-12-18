export enum DeviceType {
  ENV_SENSOR = 'ENV_SENSOR',
  HUMAN_SENSOR = 'HUMAN_SENSOR',
  AIR_CONDITIONER = 'AIR_CONDITIONER',
  LIGHT = 'LIGHT',
  CURTAIN = 'CURTAIN'
}

export enum PowerState {
  OFF = 'OFF',
  ON = 'ON'
}

export enum CompareOp {
  GT = 'GT',
  GTE = 'GTE',
  LT = 'LT',
  LTE = 'LTE',
  EQ = 'EQ'
}

export enum ActionType {
  SET_POWER = 'SET_POWER',
  SET_TARGET_VALUE = 'SET_TARGET_VALUE',
  NOTIFY = 'NOTIFY'
}

export enum LogLevel {
  INFO = 'INFO',
  SUCCESS = 'SUCCESS',
  WARN = 'WARN',
  ERROR = 'ERROR'
}

export interface DeviceInfo {
  id: string;
  name: string;
  room: string;
  type: DeviceType;
  online: boolean;
  power: PowerState;
  temperature?: number;
  humidity?: number;
  illuminance?: number;
  presence?: number;
  targetValue?: number;
  updatedAt: number;
}

export interface RuleCondition {
  deviceId: string;
  metric: string;
  operator: CompareOp;
  threshold: number;
}

export interface RuleAction {
  deviceId: string;
  type: ActionType;
  value: string;
}

export interface AutomationRule {
  id: string;
  name: string;
  description: string;
  enabled: boolean;
  conditions: RuleCondition[];
  actions: RuleAction[];
  cooldownSec: number;
  lastTriggeredAt: number;
  triggerCount: number;
  createdAt: number;
}

export interface RuleLog {
  id: string;
  time: number;
  ruleId: string;
  ruleName: string;
  level: LogLevel;
  message: string;
}

export interface PersistedState {
  version: number;
  devices: DeviceInfo[];
  rules: AutomationRule[];
  logs: RuleLog[];
  updatedAt: number;
}

export function metricLabel(metric: string): string {
  if (metric === 'temperature') {
    return '温度(℃)';
  }
  if (metric === 'humidity') {
    return '湿度(%)';
  }
  if (metric === 'illuminance') {
    return '光照(lux)';
  }
  if (metric === 'presence') {
    return '有人状态(1有人/0无人)';
  }
  if (metric === 'targetValue') {
    return '目标值';
  }
  return metric;
}

export function operatorLabel(op: CompareOp): string {
  if (op === CompareOp.GT) {
    return '>';
  }
  if (op === CompareOp.GTE) {
    return '≥';
  }
  if (op === CompareOp.LT) {
    return '<';
  }
  if (op === CompareOp.LTE) {
    return '≤';
  }
  return '=';
}

export function deviceTypeLabel(type: DeviceType): string {
  if (type === DeviceType.AIR_CONDITIONER) {
    return '空调';
  }
  if (type === DeviceType.LIGHT) {
    return '灯光';
  }
  if (type === DeviceType.CURTAIN) {
    return '窗帘';
  }
  if (type === DeviceType.HUMAN_SENSOR) {
    return '人体传感器';
  }
  return '环境传感器';
}
