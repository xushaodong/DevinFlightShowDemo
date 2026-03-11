import { AppConfig } from '../common/AppConfig';
import { DataFieldKey, ConnectionState } from '../model/FlightDataModels';
import { FlightDataStore } from '../viewmodel/FlightDataStore';
import { SocketManager } from '../viewmodel/SocketManager';
import { StatusBar } from '../view/StatusBar';
import { ChartCard } from '../view/ChartCard';

/**
 * MainPage - 大屏主界面
 * 顶部状态栏 + 2×2 网格排列 4 个图表卡片（斜距/速度/高度/航向）
 */
@Entry
@Component
struct MainPage {
  @State dataStore: FlightDataStore = FlightDataStore.getInstance();
  @State updateTrigger: number = 0;

  /** 12 个缓冲区状态（4 类 × 3 架飞机）*/
  @State rangeBuffer0: number[] = [];
  @State rangeBuffer1: number[] = [];
  @State rangeBuffer2: number[] = [];
  @State speedBuffer0: number[] = [];
  @State speedBuffer1: number[] = [];
  @State speedBuffer2: number[] = [];
  @State heightBuffer0: number[] = [];
  @State heightBuffer1: number[] = [];
  @State heightBuffer2: number[] = [];
  @State courseBuffer0: number[] = [];
  @State courseBuffer1: number[] = [];
  @State courseBuffer2: number[] = [];
  @State timeLabels: string[] = [];

  /** 最后更新时间 */
  @State lastUpdateTime: string = '';

  private socketManager: SocketManager | null = null;
  private refreshTimerId: number = -1;

  aboutToAppear(): void {
    // 初始化 AppStorage 中的连接状态
    AppStorage.setOrCreate<string>('connectionState', ConnectionState.DISCONNECTED);
    AppStorage.setOrCreate<string>('connectionInfo', '未连接');

    // 创建 SocketManager 并发起连接
    this.socketManager = new SocketManager(this.dataStore);
    this.socketManager.connect(AppConfig.SOCKET_HOST, AppConfig.SOCKET_PORT);

    // 定时刷新 UI 状态（每 500ms 检查数据存储的更新）
    this.refreshTimerId = setInterval(() => {
      this.syncBuffersFromStore();
    }, 500) as number;
  }

  aboutToDisappear(): void {
    if (this.refreshTimerId !== -1) {
      clearInterval(this.refreshTimerId);
      this.refreshTimerId = -1;
    }
    if (this.socketManager !== null) {
      this.socketManager.disconnect();
    }
  }

  /**
   * 从数据存储同步缓冲区到组件状态
   * 通过比较 updateCounter 判断是否有新数据
   */
  private syncBuffersFromStore(): void {
    const store = this.dataStore;
    if (store.updateCounter === this.updateTrigger) {
      return; // 无新数据
    }

    // 同步所有缓冲区（创建副本以触发 @State 变更）
    this.rangeBuffer0 = store.rangeBuffers[0].slice();
    this.rangeBuffer1 = store.rangeBuffers[1].slice();
    this.rangeBuffer2 = store.rangeBuffers[2].slice();
    this.speedBuffer0 = store.speedBuffers[0].slice();
    this.speedBuffer1 = store.speedBuffers[1].slice();
    this.speedBuffer2 = store.speedBuffers[2].slice();
    this.heightBuffer0 = store.heightBuffers[0].slice();
    this.heightBuffer1 = store.heightBuffers[1].slice();
    this.heightBuffer2 = store.heightBuffers[2].slice();
    this.courseBuffer0 = store.courseBuffers[0].slice();
    this.courseBuffer1 = store.courseBuffers[1].slice();
    this.courseBuffer2 = store.courseBuffers[2].slice();
    this.timeLabels = store.timeLabels.slice();
    this.lastUpdateTime = store.lastUpdateTime;
    this.updateTrigger = store.updateCounter;
  }

  build() {
    Column() {
      // 顶部状态栏
      StatusBar()

      // 主内容区：2×2 网格布局
      Grid() {
        // 斜距图表
        GridItem() {
          ChartCard({
            fieldKey: 'range' as DataFieldKey,
            buffer0: this.rangeBuffer0,
            buffer1: this.rangeBuffer1,
            buffer2: this.rangeBuffer2,
            timeLabels: this.timeLabels,
            updateCounter: this.updateTrigger
          })
        }

        // 速度图表
        GridItem() {
          ChartCard({
            fieldKey: 'speed' as DataFieldKey,
            buffer0: this.speedBuffer0,
            buffer1: this.speedBuffer1,
            buffer2: this.speedBuffer2,
            timeLabels: this.timeLabels,
            updateCounter: this.updateTrigger
          })
        }

        // 高度图表
        GridItem() {
          ChartCard({
            fieldKey: 'height' as DataFieldKey,
            buffer0: this.heightBuffer0,
            buffer1: this.heightBuffer1,
            buffer2: this.heightBuffer2,
            timeLabels: this.timeLabels,
            updateCounter: this.updateTrigger
          })
        }

        // 航向图表
        GridItem() {
          ChartCard({
            fieldKey: 'course' as DataFieldKey,
            buffer0: this.courseBuffer0,
            buffer1: this.courseBuffer1,
            buffer2: this.courseBuffer2,
            timeLabels: this.timeLabels,
            updateCounter: this.updateTrigger
          })
        }
      }
      .columnsTemplate('1fr 1fr')
      .rowsTemplate('1fr 1fr')
      .columnsGap(12)
      .rowsGap(12)
      .padding(12)
      .layoutWeight(1)
      .width('100%')

      // 底部信息栏
      Row() {
        Text('FlightViz v2.0')
          .fontSize(11)
          .fontColor('#556677')
        Blank()
        Text(`数据最后更新: ${this.lastUpdateTime || '--:--:--'}`)
          .fontSize(11)
          .fontColor('#556677')
        Blank()
        Text('数据源: TCP Socket 实时推送')
          .fontSize(11)
          .fontColor('#556677')
      }
      .width('100%')
      .height(28)
      .padding({ left: 24, right: 24 })
      .backgroundColor('#0A1628')
      .border({ width: { top: 1 }, color: '#1E3A5F' })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppConfig.BG_COLOR)
  }
}
