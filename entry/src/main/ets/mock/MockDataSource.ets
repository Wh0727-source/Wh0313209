export interface SensorSample {
  deviceId: string;
  metric: string;
  value: number;
}

export class MockDataSource {
  private tickCount: number = 0;
  private timerId: number = -1;

  start(intervalMs: number, callback: () => void): void {
    this.stop();
    this.timerId = setInterval(callback, intervalMs);
  }

  stop(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  nextSamples(): SensorSample[] {
    this.tickCount += 1;
    const t = this.tickCount;
    const temperature = Number((27.4 + Math.sin(t / 2.1) * 2.7).toFixed(1));
    const humidity = Number((54 + Math.cos(t / 3.0) * 8).toFixed(1));
    const illuminance = Math.round(430 + Math.cos(t / 2.6) * 260);
    const presence = t % 16 < 10 ? 1 : 0;

    return [
      { deviceId: 'sensor_env', metric: 'temperature', value: temperature },
      { deviceId: 'sensor_env', metric: 'humidity', value: humidity },
      { deviceId: 'sensor_light', metric: 'illuminance', value: illuminance },
      { deviceId: 'sensor_presence', metric: 'presence', value: presence }
    ];
  }
}
