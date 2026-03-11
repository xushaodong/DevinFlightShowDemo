import { AppConfig } from '../common/AppConfig';
import { DataFieldKey } from '../model/FlightDataModels';
import { ThresholdChecker } from '../viewmodel/ThresholdChecker';
import { LineChartCanvas } from './LineChartCanvas';

/**
 * ChartCard - 单个数据类型的图表卡片
 * 包含标题（中英双语+单位）、图例（3架飞机颜色标识）、折线图区域
 */
@Component
export struct ChartCard {
  /** 数据类型 */
  fieldKey: DataFieldKey = 'range';
  /** 3 架飞机的数据缓冲区 */
  @Prop buffer0: number[] = [];
  @Prop buffer1: number[] = [];
  @Prop buffer2: number[] = [];
  /** 时间标签 */
  @Prop timeLabels: string[] = [];
  /** 更新计数器 */
  @Prop updateCounter: number = 0;

  /**
   * 获取数据类型标签
   */
  private getLabel(): string {
    const label = AppConfig.DATA_TYPE_LABELS.get(this.fieldKey);
    return label !== undefined ? label : this.fieldKey;
  }

  /**
   * 获取数据单位
   */
  private getUnit(): string {
    const unit = AppConfig.DATA_TYPE_UNITS.get(this.fieldKey);
    return unit !== undefined ? unit : '';
  }

  /**
   * 检查当前图表是否存在告警
   */
  private hasAlarm(): boolean {
    if (!ThresholdChecker.isAlarmField(this.fieldKey)) {
      return false;
    }
    const buffers: number[][] = [this.buffer0, this.buffer1, this.buffer2];
    for (let a = 0; a < buffers.length; a++) {
      if (ThresholdChecker.hasAlarm(this.fieldKey, buffers[a])) {
        return true;
      }
    }
    return false;
  }

  build() {
    Column() {
      // 头部：标题 + 单位 + 图例
      Row() {
        // 标题和单位
        Row() {
          Text(this.getLabel())
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#E0E8F0')
          Text(` (${this.getUnit()})`)
            .fontSize(12)
            .fontColor('#667788')
            .margin({ left: 4 })
        }

        Blank()

        // 图例
        Row() {
          ForEach(AppConfig.AIRCRAFT_NAMES, (name: string, index: number) => {
            Row() {
              Row()
                .width(12)
                .height(3)
                .backgroundColor(AppConfig.AIRCRAFT_COLORS[index])
                .borderRadius(1)
              Text(name)
                .fontSize(10)
                .fontColor('#8899AA')
                .margin({ left: 4 })
            }
            .margin({ left: index > 0 ? 12 : 0 })
            .alignItems(VerticalAlign.Center)
          }, (name: string, index: number) => `legend_${index}_${name}`)
        }
      }
      .width('100%')
      .height(36)
      .padding({ left: 12, right: 12 })
      .alignItems(VerticalAlign.Center)

      // 图表区域
      LineChartCanvas({
        fieldKey: this.fieldKey,
        buffer0: this.buffer0,
        buffer1: this.buffer1,
        buffer2: this.buffer2,
        timeLabels: this.timeLabels,
        updateCounter: this.updateCounter
      })
        .width('100%')
        .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppConfig.CARD_BG_COLOR)
    .borderRadius(8)
    .border({
      width: 1,
      color: this.hasAlarm() ? '#EF4444' : '#1E3A5F'
    })
    .clip(true)
  }
}
