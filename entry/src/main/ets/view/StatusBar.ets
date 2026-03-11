import { ConnectionState } from '../model/FlightDataModels';

/**
 * StatusBar - 顶部状态栏组件
 * 显示应用名称、当前时间（实时更新）、Socket 连接状态指示灯
 */
@Component
export struct StatusBar {
  @StorageProp('connectionState') connectionState: string = ConnectionState.DISCONNECTED;
  @StorageProp('connectionInfo') connectionInfo: string = '未连接';
  @State currentTime: string = '';
  private timerId: number = -1;

  aboutToAppear(): void {
    this.updateTime();
    this.timerId = setInterval(() => {
      this.updateTime();
    }, 1000) as number;
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
  }

  private updateTime(): void {
    const now = new Date();
    const year = now.getFullYear();
    const month = (now.getMonth() + 1).toString().padStart(2, '0');
    const day = now.getDate().toString().padStart(2, '0');
    const hours = now.getHours().toString().padStart(2, '0');
    const minutes = now.getMinutes().toString().padStart(2, '0');
    const seconds = now.getSeconds().toString().padStart(2, '0');
    this.currentTime = `${year}-${month}-${day} ${hours}:${minutes}:${seconds}`;
  }

  /**
   * 获取连接状态指示灯颜色
   */
  private getStatusColor(): ResourceColor {
    if (this.connectionState === ConnectionState.CONNECTED) {
      return '#10B981'; // 绿色
    } else if (this.connectionState === ConnectionState.RECONNECTING) {
      return '#F59E0B'; // 黄色
    } else {
      return '#EF4444'; // 红色
    }
  }

  /**
   * 获取连接状态文字
   */
  private getStatusText(): string {
    if (this.connectionState === ConnectionState.CONNECTED) {
      return '已连接';
    } else if (this.connectionState === ConnectionState.RECONNECTING) {
      return '重连中';
    } else {
      return '连接断开';
    }
  }

  build() {
    Row() {
      // 左侧：应用名称
      Row() {
        Text('FlightViz')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#00C6FF')
        Text(' HarmonyOS')
          .fontSize(16)
          .fontColor('#8899AA')
          .margin({ left: 4 })
        Text(' - 民航飞行数据可视化大屏')
          .fontSize(14)
          .fontColor('#667788')
          .margin({ left: 8 })
      }
      .alignItems(VerticalAlign.Center)

      Blank()

      // 中间：当前时间
      Text(this.currentTime)
        .fontSize(16)
        .fontColor('#CCDDEE')
        .fontWeight(FontWeight.Medium)

      Blank()

      // 右侧：连接状态
      Row() {
        // 状态指示灯
        Circle({ width: 10, height: 10 })
          .fill(this.getStatusColor())
          .margin({ right: 8 })

        Text(this.getStatusText())
          .fontSize(14)
          .fontColor(this.getStatusColor())

        Text(` ${this.connectionInfo}`)
          .fontSize(12)
          .fontColor('#8899AA')
          .margin({ left: 8 })
      }
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height(60)
    .padding({ left: 24, right: 24 })
    .backgroundColor('#0A1628')
    .alignItems(VerticalAlign.Center)
    .border({ width: { bottom: 1 }, color: '#1E3A5F' })
  }
}
