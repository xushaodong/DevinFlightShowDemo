/**
 * 飞行数据帧接口 - 对应服务端推送的 JSON 数据结构
 * 每个字段为 3×N 二维数组（3架飞机，每次推送N个时序点）
 */
export interface FlightFrame {
  /** 斜距(km)：3组数据 */
  range: number[][];
  /** 速度(kn)：3组数据 */
  speed: number[][];
  /** 高度(m)：3组数据 */
  height: number[][];
  /** 航向(°)：3组数据 */
  course: number[][];
}

/**
 * 数据类型枚举
 */
export type DataFieldKey = 'range' | 'speed' | 'height' | 'course';

/**
 * 连接状态枚举
 */
export enum ConnectionState {
  CONNECTED = 'connected',
  RECONNECTING = 'reconnecting',
  DISCONNECTED = 'disconnected'
}

/**
 * 图表绘制所需的点坐标
 */
export interface ChartPoint {
  x: number;
  y: number;
  value: number;
  isAlarm: boolean;
}
