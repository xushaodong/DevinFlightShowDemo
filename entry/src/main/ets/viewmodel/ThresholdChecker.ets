import { AppConfig } from '../common/AppConfig';
import { DataFieldKey } from '../model/FlightDataModels';

/**
 * ThresholdChecker - 实时检测告警条件，生成告警索引集合
 * 斜距 > 16 或 高度 < 7190 时触发告警
 */
export class ThresholdChecker {
  /**
   * 检查指定数据点是否为告警点
   * @param fieldKey 数据类型
   * @param value 数据值
   * @returns 是否告警
   */
  static isAlarm(fieldKey: DataFieldKey, value: number): boolean {
    if (fieldKey === 'range' && value > AppConfig.RANGE_ALARM_THRESHOLD) {
      return true;
    }
    if (fieldKey === 'height' && value < AppConfig.HEIGHT_ALARM_THRESHOLD) {
      return true;
    }
    return false;
  }

  /**
   * 批量检查缓冲区数据，返回告警索引集合
   * @param fieldKey 数据类型
   * @param dataBuffer 数据缓冲区
   * @returns 告警索引数组
   */
  static getAlarmIndices(fieldKey: DataFieldKey, dataBuffer: number[]): number[] {
    const alarmIndices: number[] = [];
    for (let i = 0; i < dataBuffer.length; i++) {
      if (ThresholdChecker.isAlarm(fieldKey, dataBuffer[i])) {
        alarmIndices.push(i);
      }
    }
    return alarmIndices;
  }

  /**
   * 检查缓冲区中是否存在任何告警
   * @param fieldKey 数据类型
   * @param dataBuffer 数据缓冲区
   * @returns 是否存在告警
   */
  static hasAlarm(fieldKey: DataFieldKey, dataBuffer: number[]): boolean {
    for (let i = 0; i < dataBuffer.length; i++) {
      if (ThresholdChecker.isAlarm(fieldKey, dataBuffer[i])) {
        return true;
      }
    }
    return false;
  }

  /**
   * 检查指定数据类型是否支持告警检测
   */
  static isAlarmField(fieldKey: DataFieldKey): boolean {
    return fieldKey === 'range' || fieldKey === 'height';
  }
}
