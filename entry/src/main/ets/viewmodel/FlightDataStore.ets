import { AppConfig } from '../common/AppConfig';
import { FlightFrame, DataFieldKey } from '../model/FlightDataModels';

/**
 * FlightDataStore - 维护 4×3 共 12 个环形缓冲区（每个最大容量 30）
 * 使用 @Observed 装饰器，数据变更自动驱动 UI 重绘
 */
@Observed
export class FlightDataStore {
  private static instance: FlightDataStore | null = null;

  /** 4 类数据 × 3 架飞机 = 12 个缓冲区 */
  rangeBuffers: number[][] = [[], [], []];
  speedBuffers: number[][] = [[], [], []];
  heightBuffers: number[][] = [[], [], []];
  courseBuffers: number[][] = [[], [], []];

  /** 时间标签缓冲区（所有图表共享同一时间轴） */
  timeLabels: string[] = [];

  /** 数据更新计数器，用于触发 UI 响应式更新 */
  updateCounter: number = 0;

  /** 最后更新时间 */
  lastUpdateTime: string = '';

  static getInstance(): FlightDataStore {
    if (FlightDataStore.instance === null) {
      FlightDataStore.instance = new FlightDataStore();
    }
    return FlightDataStore.instance;
  }

  /**
   * 追加一帧数据到缓冲区
   * 每帧包含 10 个时序点，逐一追加后保持最多 30 条
   */
  appendFrame(frame: FlightFrame): void {
    const fieldKeys: DataFieldKey[] = ['range', 'speed', 'height', 'course'];

    for (const key of fieldKeys) {
      const frameData: number[][] = frame[key];
      if (!frameData || frameData.length < AppConfig.AIRCRAFT_COUNT) {
        continue;
      }
      const buffers = this.getBuffersByKey(key);
      for (let aircraftIdx = 0; aircraftIdx < AppConfig.AIRCRAFT_COUNT; aircraftIdx++) {
        const points: number[] = frameData[aircraftIdx];
        if (!points) {
          continue;
        }
        for (let p = 0; p < points.length; p++) {
          buffers[aircraftIdx].push(points[p]);
        }
        // 超过最大容量则从队头删除
        if (buffers[aircraftIdx].length > AppConfig.BUFFER_MAX_SIZE) {
          buffers[aircraftIdx].splice(0, buffers[aircraftIdx].length - AppConfig.BUFFER_MAX_SIZE);
        }
      }
    }

    // 同步更新时间标签
    this.updateTimeLabels();

    // 记录最后更新时间
    const now = new Date();
    this.lastUpdateTime = this.formatTime(now);

    // 递增更新计数器以触发 UI 刷新
    this.updateCounter++;
  }

  /**
   * 根据数据类型 key 获取对应的缓冲区数组
   */
  getBuffersByKey(key: DataFieldKey): number[][] {
    switch (key) {
      case 'range':
        return this.rangeBuffers;
      case 'speed':
        return this.speedBuffers;
      case 'height':
        return this.heightBuffers;
      case 'course':
        return this.courseBuffers;
      default:
        return [[], [], []];
    }
  }

  /**
   * 更新时间标签数组，保持与数据缓冲区同步
   */
  private updateTimeLabels(): void {
    // 以 rangeBuffers[0] 的长度为基准生成时间标签
    const dataLength = this.rangeBuffers[0].length;
    const now = new Date();

    // 重新生成时间标签
    this.timeLabels = [];
    for (let i = dataLength - 1; i >= 0; i--) {
      const time = new Date(now.getTime() - i * 1000);
      this.timeLabels.push(this.formatTime(time));
    }
  }

  /**
   * 格式化时间为 HH:mm:ss
   */
  private formatTime(date: Date): string {
    const hours = date.getHours().toString().padStart(2, '0');
    const minutes = date.getMinutes().toString().padStart(2, '0');
    const seconds = date.getSeconds().toString().padStart(2, '0');
    return `${hours}:${minutes}:${seconds}`;
  }

  /**
   * 清空所有缓冲区
   */
  clearAll(): void {
    this.rangeBuffers = [[], [], []];
    this.speedBuffers = [[], [], []];
    this.heightBuffers = [[], [], []];
    this.courseBuffers = [[], [], []];
    this.timeLabels = [];
    this.updateCounter = 0;
  }
}
