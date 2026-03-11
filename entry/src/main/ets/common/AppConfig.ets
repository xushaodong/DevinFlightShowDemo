/**
 * AppConfig - 统一管理 Socket 地址、端口、告警阈值等可配置参数
 */
export class AppConfig {
  /** TCP Socket 服务端 IP 地址 */
  static readonly SOCKET_HOST: string = '192.168.1.100';

  /** TCP Socket 服务端端口 */
  static readonly SOCKET_PORT: number = 9600;

  /** Socket 连接超时时间（毫秒） */
  static readonly SOCKET_TIMEOUT: number = 5000;

  /** 重连初始延迟（毫秒） */
  static readonly RECONNECT_INITIAL_DELAY: number = 1000;

  /** 重连最大延迟（毫秒） */
  static readonly RECONNECT_MAX_DELAY: number = 30000;

  /** 重连失败上限次数，超过后显示"连接断开" */
  static readonly RECONNECT_MAX_ATTEMPTS: number = 5;

  /** 数据缓冲区最大容量 */
  static readonly BUFFER_MAX_SIZE: number = 30;

  /** 每帧推送的时序点数 */
  static readonly POINTS_PER_FRAME: number = 10;

  /** 监控飞机数量 */
  static readonly AIRCRAFT_COUNT: number = 3;

  /** 斜距告警阈值：range > RANGE_ALARM_THRESHOLD 时触发告警 */
  static readonly RANGE_ALARM_THRESHOLD: number = 16;

  /** 高度告警阈值：height < HEIGHT_ALARM_THRESHOLD 时触发告警 */
  static readonly HEIGHT_ALARM_THRESHOLD: number = 7190;

  /** 飞机显示名称 */
  static readonly AIRCRAFT_NAMES: string[] = ['飞机-01', '飞机-02', '飞机-03'];

  /** 飞机折线颜色 */
  static readonly AIRCRAFT_COLORS: string[] = ['#00C6FF', '#10B981', '#F59E0B'];

  /** 数据类型中英文名称映射 */
  static readonly DATA_TYPE_LABELS: Map<string, string> = new Map([
    ['range', '斜距 Range'],
    ['speed', '速度 Speed'],
    ['height', '高度 Height'],
    ['course', '航向 Course']
  ]);

  /** 数据类型单位映射 */
  static readonly DATA_TYPE_UNITS: Map<string, string> = new Map([
    ['range', 'km'],
    ['speed', 'kn'],
    ['height', 'm'],
    ['course', '°']
  ]);

  /** 深色背景色 */
  static readonly BG_COLOR: string = '#0D1B2A';

  /** 卡片背景色 */
  static readonly CARD_BG_COLOR: string = '#1B2838';

  /** 科技蓝主色调 */
  static readonly PRIMARY_COLOR: string = '#00C6FF';

  /** 告警红色 */
  static readonly ALARM_COLOR: string = '#EF4444';

  /** 网格线颜色 */
  static readonly GRID_COLOR: string = '#1E3A5F';

  /** 坐标轴文字颜色 */
  static readonly AXIS_TEXT_COLOR: string = '#8899AA';

  /** 图表绘制区域内边距 */
  static readonly CHART_PADDING_LEFT: number = 60;
  static readonly CHART_PADDING_RIGHT: number = 20;
  static readonly CHART_PADDING_TOP: number = 20;
  static readonly CHART_PADDING_BOTTOM: number = 35;
}
