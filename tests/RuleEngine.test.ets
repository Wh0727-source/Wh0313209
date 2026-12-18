import { describe, it, expect } from '@ohos/hypium';
import { RuleEngine } from '../entry/src/main/ets/engine/RuleEngine';
import {
  ActionType,
  CompareOp,
  DeviceInfo,
  DeviceType,
  LogLevel,
  PowerState,
  AutomationRule,
  RuleLog
} from '../entry/src/main/ets/model/Types';

export default function ruleEngineTest() {
  describe('RuleEngineUnitTest', () => {
    it('test_high_temperature_turn_on_ac', 0, () => {
      const sensor: DeviceInfo = {
        id: 'sensor_temp', name: '温度传感器', room: '客厅', type: DeviceType.ENV_SENSOR,
        online: true, power: PowerState.ON, temperature: 26, updatedAt: 0
      };
      const ac: DeviceInfo = {
        id: 'ac', name: '空调', room: '客厅', type: DeviceType.AIR_CONDITIONER,
        online: true, power: PowerState.OFF, targetValue: 26, updatedAt: 0
      };
      const logs: RuleLog[] = [];
      const rule: AutomationRule = {
        id: 'r1', name: '高温制冷', description: '', enabled: true,
        conditions: [{ deviceId: sensor.id, metric: 'temperature', operator: CompareOp.GT, threshold: 28 }],
        actions: [{ deviceId: ac.id, type: ActionType.SET_POWER, value: PowerState.ON }],
        cooldownSec: 0, lastTriggeredAt: 0, triggerCount: 0, createdAt: 0
      };
      const engine = new RuleEngine([sensor, ac], [rule], logs);
      engine.applySensorValue(sensor.id, 'temperature', 30, 1000);
      engine.evaluate(1000);
      expect(ac.power).assertEqual(PowerState.ON);
      expect(rule.triggerCount).assertEqual(1);
    });

    it('test_boundary_equal_threshold', 0, () => {
      const sensor: DeviceInfo = {
        id: 'sensor_temp', name: '温度传感器', room: '客厅', type: DeviceType.ENV_SENSOR,
        online: true, power: PowerState.ON, temperature: 28, updatedAt: 0
      };
      const ac: DeviceInfo = {
        id: 'ac', name: '空调', room: '客厅', type: DeviceType.AIR_CONDITIONER,
        online: true, power: PowerState.OFF, updatedAt: 0
      };
      const logs: RuleLog[] = [];
      const rule: AutomationRule = {
        id: 'r2', name: '严格大于', description: '', enabled: true,
        conditions: [{ deviceId: sensor.id, metric: 'temperature', operator: CompareOp.GT, threshold: 28 }],
        actions: [{ deviceId: ac.id, type: ActionType.SET_POWER, value: PowerState.ON }],
        cooldownSec: 0, lastTriggeredAt: 0, triggerCount: 0, createdAt: 0
      };
      const engine = new RuleEngine([sensor, ac], [rule], logs);
      engine.evaluate(1000);
      expect(ac.power).assertEqual(PowerState.OFF);
    });

    it('test_missing_action_device', 0, () => {
      const sensor: DeviceInfo = {
        id: 'sensor_temp', name: '温度传感器', room: '客厅', type: DeviceType.ENV_SENSOR,
        online: true, power: PowerState.ON, temperature: 31, updatedAt: 0
      };
      const logs: RuleLog[] = [];
      const rule: AutomationRule = {
        id: 'r3', name: '异常动作', description: '', enabled: true,
        conditions: [{ deviceId: sensor.id, metric: 'temperature', operator: CompareOp.GT, threshold: 28 }],
        actions: [{ deviceId: 'missing', type: ActionType.SET_POWER, value: PowerState.ON }],
        cooldownSec: 0, lastTriggeredAt: 0, triggerCount: 0, createdAt: 0
      };
      const engine = new RuleEngine([sensor], [rule], logs);
      let threw = false;
      try {
        engine.evaluate(1000);
      } catch (error) {
        threw = true;
      }
      expect(threw).assertFalse();
      expect(logs.length > 0).assertTrue();
      expect(logs[0].level === LogLevel.ERROR || logs[0].level === LogLevel.WARN).assertTrue();
    });
  });
}
