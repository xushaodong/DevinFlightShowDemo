import { socket } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppConfig } from '../common/AppConfig';
import { FlightFrame, ConnectionState } from '../model/FlightDataModels';
import { FlightDataStore } from './FlightDataStore';

const TAG: string = '[SocketManager]';

/**
 * SocketManager - 封装 @ohos.net.socket，管理 TCP 连接生命周期、断线重连
 */
export class SocketManager {
  private tcpSocket: socket.TCPSocket | null = null;
  private reconnectTimerId: number = -1;
  private reconnectDelay: number = AppConfig.RECONNECT_INITIAL_DELAY;
  private reconnectAttempts: number = 0;
  private isConnecting: boolean = false;
  private dataStore: FlightDataStore;

  /** 数据接收缓冲区，用于处理 TCP 粘包/拆包 */
  private receiveBuffer: string = '';

  constructor(dataStore: FlightDataStore) {
    this.dataStore = dataStore;
  }

  /**
   * 发起 TCP Socket 连接
   */
  connect(host: string, port: number): void {
    if (this.isConnecting) {
      return;
    }
    this.isConnecting = true;

    // 更新连接状态
    AppStorage.setOrCreate<string>('connectionState', ConnectionState.RECONNECTING);
    AppStorage.setOrCreate<string>('connectionInfo', `连接中 ${host}:${port}...`);

    console.info(`${TAG} 正在连接 ${host}:${port}`);

    // 创建 TCP Socket 实例
    this.tcpSocket = socket.constructTCPSocketInstance();

    // 先注册事件监听
    this.registerListeners();

    // 发起连接
    const connectOptions: socket.TCPConnectOptions = {
      address: {
        address: host,
        port: port,
        family: 1
      },
      timeout: AppConfig.SOCKET_TIMEOUT
    };

    this.tcpSocket.connect(connectOptions).then(() => {
      this.onConnected(host, port);
    }).catch((err: BusinessError) => {
      console.error(`${TAG} 连接失败: ${JSON.stringify(err)}`);
      this.isConnecting = false;
      this.scheduleReconnect(host, port);
    });
  }

  /**
   * 连接成功回调
   */
  private onConnected(host: string, port: number): void {
    console.info(`${TAG} 连接成功 ${host}:${port}`);
    this.isConnecting = false;
    this.reconnectDelay = AppConfig.RECONNECT_INITIAL_DELAY;
    this.reconnectAttempts = 0;
    this.receiveBuffer = '';

    // 更新连接状态
    AppStorage.setOrCreate<string>('connectionState', ConnectionState.CONNECTED);
    AppStorage.setOrCreate<string>('connectionInfo', `${host}:${port}`);
  }

  /**
   * 注册 Socket 事件监听
   */
  private registerListeners(): void {
    if (this.tcpSocket === null) {
      return;
    }

    // 接收消息事件
    this.tcpSocket.on('message', (info: socket.SocketMessageInfo) => {
      this.onMessageReceived(info);
    });

    // 连接关闭事件
    this.tcpSocket.on('close', () => {
      console.info(`${TAG} 连接已关闭`);
      AppStorage.setOrCreate<string>('connectionState', ConnectionState.RECONNECTING);
      AppStorage.setOrCreate<string>('connectionInfo', '连接已关闭，正在重连...');
      this.scheduleReconnect(AppConfig.SOCKET_HOST, AppConfig.SOCKET_PORT);
    });

    // 错误事件
    this.tcpSocket.on('error', (err: BusinessError) => {
      console.error(`${TAG} Socket 错误: ${JSON.stringify(err)}`);
      AppStorage.setOrCreate<string>('connectionState', ConnectionState.RECONNECTING);
      AppStorage.setOrCreate<string>('connectionInfo', '连接错误，正在重连...');
      this.unregisterListeners();
      this.scheduleReconnect(AppConfig.SOCKET_HOST, AppConfig.SOCKET_PORT);
    });
  }

  /**
   * 注销事件监听
   */
  private unregisterListeners(): void {
    if (this.tcpSocket === null) {
      return;
    }
    try {
      this.tcpSocket.off('message');
      this.tcpSocket.off('close');
      this.tcpSocket.off('error');
    } catch (e) {
      console.error(`${TAG} 注销监听异常: ${JSON.stringify(e)}`);
    }
  }

  /**
   * 处理接收到的消息
   * TCP 是字节流协议，需要处理粘包/拆包
   */
  private onMessageReceived(info: socket.SocketMessageInfo): void {
    try {
      const buffer: ArrayBuffer = info.message;
      const decoder = util.TextDecoder.create('utf-8');
      const input = new Uint8Array(buffer);
      const str: string = decoder.decodeWithStream(input);

      if (!str || str.trim().length === 0) {
        return;
      }

      console.info(`${TAG} 收到数据片段，长度: ${str.length}`);

      // 拼接到接收缓冲区
      this.receiveBuffer += str;

      // 尝试解析完整的 JSON 对象
      this.tryParseBuffer();
    } catch (err) {
      console.error(`${TAG} 消息处理异常: ${JSON.stringify(err)}`);
    }
  }

  /**
   * 尝试从缓冲区解析完整的 JSON 数据帧
   * 使用大括号计数法检测完整 JSON
   */
  private tryParseBuffer(): void {
    let braceCount = 0;
    let startIdx = -1;

    for (let i = 0; i < this.receiveBuffer.length; i++) {
      const ch = this.receiveBuffer[i];
      if (ch === '{') {
        if (braceCount === 0) {
          startIdx = i;
        }
        braceCount++;
      } else if (ch === '}') {
        braceCount--;
        if (braceCount === 0 && startIdx >= 0) {
          const jsonStr = this.receiveBuffer.substring(startIdx, i + 1);
          this.receiveBuffer = this.receiveBuffer.substring(i + 1);
          this.parseAndAppendFrame(jsonStr);
          // 递归处理剩余缓冲区中可能存在的其他帧
          if (this.receiveBuffer.length > 0) {
            this.tryParseBuffer();
          }
          return;
        }
      }
    }
  }

  /**
   * 解析 JSON 字符串并追加到数据存储
   */
  private parseAndAppendFrame(jsonStr: string): void {
    try {
      const parsed = JSON.parse(jsonStr) as FlightFrame;

      // 校验数据结构
      if (!parsed.range || !parsed.speed || !parsed.height || !parsed.course) {
        console.error(`${TAG} 数据帧缺少必要字段`);
        return;
      }

      // 追加到数据存储
      this.dataStore.appendFrame(parsed);
      console.info(`${TAG} 数据帧解析成功，updateCounter: ${this.dataStore.updateCounter}`);
    } catch (err) {
      console.error(`${TAG} JSON 解析失败: ${JSON.stringify(err)}`);
    }
  }

  /**
   * 调度重连（指数退避：1s/2s/4s/.../30s 上限）
   */
  private scheduleReconnect(host: string, port: number): void {
    this.reconnectAttempts++;

    if (this.reconnectAttempts > AppConfig.RECONNECT_MAX_ATTEMPTS) {
      // 超过最大重连次数
      AppStorage.setOrCreate<string>('connectionState', ConnectionState.DISCONNECTED);
      AppStorage.setOrCreate<string>('connectionInfo', '连接断开');
      console.error(`${TAG} 重连失败超过 ${AppConfig.RECONNECT_MAX_ATTEMPTS} 次，停止重连`);
      return;
    }

    AppStorage.setOrCreate<string>('connectionState', ConnectionState.RECONNECTING);
    AppStorage.setOrCreate<string>('connectionInfo',
      `重连中 (${this.reconnectAttempts}/${AppConfig.RECONNECT_MAX_ATTEMPTS})...`);

    console.info(`${TAG} ${this.reconnectDelay}ms 后进行第 ${this.reconnectAttempts} 次重连`);

    this.reconnectTimerId = setTimeout(() => {
      this.closeSocket();
      this.connect(host, port);
    }, this.reconnectDelay) as number;

    // 指数退避
    this.reconnectDelay = Math.min(this.reconnectDelay * 2, AppConfig.RECONNECT_MAX_DELAY);
  }

  /**
   * 关闭 Socket 连接
   */
  closeSocket(): void {
    if (this.reconnectTimerId !== -1) {
      clearTimeout(this.reconnectTimerId);
      this.reconnectTimerId = -1;
    }

    this.unregisterListeners();

    if (this.tcpSocket !== null) {
      this.tcpSocket.close().then(() => {
        console.info(`${TAG} Socket 已关闭`);
      }).catch((err: BusinessError) => {
        console.error(`${TAG} Socket 关闭异常: ${JSON.stringify(err)}`);
      });
      this.tcpSocket = null;
    }

    this.isConnecting = false;
    this.receiveBuffer = '';
  }

  /**
   * 断开连接（应用进入后台时调用）
   */
  disconnect(): void {
    this.closeSocket();
    AppStorage.setOrCreate<string>('connectionState', ConnectionState.DISCONNECTED);
    AppStorage.setOrCreate<string>('connectionInfo', '已断开');
  }

  /**
   * 重新连接（应用回到前台时调用）
   */
  reconnect(): void {
    this.reconnectAttempts = 0;
    this.reconnectDelay = AppConfig.RECONNECT_INITIAL_DELAY;
    this.connect(AppConfig.SOCKET_HOST, AppConfig.SOCKET_PORT);
  }
}
