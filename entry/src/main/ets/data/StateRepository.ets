import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { PersistedState } from '../model/Types';

const STORE_NAME: string = 'smart_home_rule_hub';
const STATE_KEY: string = 'persisted_state_v1';

export class StateRepository {
  private prefs: preferences.Preferences | null = null;

  async init(context: common.Context): Promise<void> {
    this.prefs = await preferences.getPreferences(context, STORE_NAME);
  }

  async load(): Promise<PersistedState | null> {
    if (this.prefs === null) {
      return null;
    }
    const raw = await this.prefs.get(STATE_KEY, '') as string;
    if (raw.length === 0) {
      return null;
    }
    return JSON.parse(raw) as PersistedState;
  }

  async save(state: PersistedState): Promise<boolean> {
    if (this.prefs === null) {
      return false;
    }
    await this.prefs.put(STATE_KEY, JSON.stringify(state));
    await this.prefs.flush();
    return true;
  }

  async clear(): Promise<void> {
    if (this.prefs === null) {
      return;
    }
    await this.prefs.delete(STATE_KEY);
    await this.prefs.flush();
  }
}
