import { AppConfig } from '../common/AppConfig';
import { DataFieldKey, ChartPoint } from '../model/FlightDataModels';
import { ThresholdChecker } from '../viewmodel/ThresholdChecker';

/**
 * LineChartCanvas - 基于 ArkUI Canvas 自绘折线图 + 预警三角形标记
 * 支持同时绘制 3 条折线（3 架飞机），贝塞尔曲线平滑，告警标记
 */
@Component
export struct LineChartCanvas {
  /** 数据类型 */
  fieldKey: DataFieldKey = 'range';
  /** 3 架飞机的数据缓冲区 */
  @Prop buffer0: number[] = [];
  @Prop buffer1: number[] = [];
  @Prop buffer2: number[] = [];
  /** 时间标签 */
  @Prop timeLabels: string[] = [];
  /** 更新计数器（触发重绘） */
  @Prop @Watch('onDataUpdate') updateCounter: number = 0;

  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings);
  private canvasWidth: number = 0;
  private canvasHeight: number = 0;

  onDataUpdate(): void {
    this.drawChart();
  }

  /**
   * 数据值转 Canvas X 像素坐标
   */
  private xPixel(index: number, total: number): number {
    if (total <= 1) {
      return AppConfig.CHART_PADDING_LEFT;
    }
    const drawWidth = this.canvasWidth - AppConfig.CHART_PADDING_LEFT - AppConfig.CHART_PADDING_RIGHT;
    return AppConfig.CHART_PADDING_LEFT + (index / (total - 1)) * drawWidth;
  }

  /**
   * 数据值转 Canvas Y 像素坐标
   */
  private yPixel(value: number, minVal: number, maxVal: number): number {
    if (maxVal === minVal) {
      return AppConfig.CHART_PADDING_TOP + (this.canvasHeight - AppConfig.CHART_PADDING_TOP - AppConfig.CHART_PADDING_BOTTOM) / 2;
    }
    const ratio = (value - minVal) / (maxVal - minVal);
    return AppConfig.CHART_PADDING_TOP + (1 - ratio) * (this.canvasHeight - AppConfig.CHART_PADDING_TOP - AppConfig.CHART_PADDING_BOTTOM);
  }

  /**
   * 计算所有缓冲区的全局 min/max，并留出 10% 上下余量
   */
  private calcYRange(buffers: number[][]): [number, number] {
    let min = Number.MAX_VALUE;
    let max = -Number.MAX_VALUE;

    for (let a = 0; a < buffers.length; a++) {
      for (let i = 0; i < buffers[a].length; i++) {
        const v = buffers[a][i];
        if (v < min) {
          min = v;
        }
        if (v > max) {
          max = v;
        }
      }
    }

    if (min === Number.MAX_VALUE) {
      min = 0;
      max = 100;
    }

    const range = max - min;
    const margin = range * 0.1;
    return [min - margin, max + margin];
  }

  /**
   * 构建单条折线的点数组
   */
  private buildPoints(buffer: number[], total: number, minVal: number, maxVal: number): ChartPoint[] {
    const points: ChartPoint[] = [];
    for (let i = 0; i < buffer.length; i++) {
      points.push({
        x: this.xPixel(i, total),
        y: this.yPixel(buffer[i], minVal, maxVal),
        value: buffer[i],
        isAlarm: ThresholdChecker.isAlarm(this.fieldKey, buffer[i])
      });
    }
    return points;
  }

  /**
   * 主绘制方法
   */
  private drawChart(): void {
    if (this.canvasWidth === 0 || this.canvasHeight === 0) {
      return;
    }

    const ctx = this.ctx;
    const w = this.canvasWidth;
    const h = this.canvasHeight;

    // 清空画布
    ctx.clearRect(0, 0, w, h);

    // 绘制背景
    ctx.fillStyle = AppConfig.CARD_BG_COLOR;
    ctx.fillRect(0, 0, w, h);

    const buffers: number[][] = [this.buffer0, this.buffer1, this.buffer2];
    const total = Math.max(this.buffer0.length, this.buffer1.length, this.buffer2.length);

    if (total === 0) {
      // 无数据时显示提示
      ctx.fillStyle = '#667788';
      ctx.font = '14px sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText('等待数据...', w / 2, h / 2);
      return;
    }

    // 计算 Y 轴范围
    const yRange = this.calcYRange(buffers);
    const minVal = yRange[0];
    const maxVal = yRange[1];

    // 绘制网格线
    this.drawGrid(ctx, w, h, minVal, maxVal, total);

    // 绘制 3 条折线
    for (let a = 0; a < AppConfig.AIRCRAFT_COUNT; a++) {
      if (buffers[a].length === 0) {
        continue;
      }
      const points = this.buildPoints(buffers[a], total, minVal, maxVal);
      this.drawSmoothLine(ctx, points, AppConfig.AIRCRAFT_COLORS[a]);

      // 绘制数据点
      this.drawDataPoints(ctx, points, AppConfig.AIRCRAFT_COLORS[a]);

      // 绘制告警标记
      if (ThresholdChecker.isAlarmField(this.fieldKey)) {
        this.drawAlarmMarkers(ctx, points);
      }
    }
  }

  /**
   * 绘制网格线和坐标轴
   */
  private drawGrid(ctx: CanvasRenderingContext2D, w: number, h: number,
    minVal: number, maxVal: number, totalPoints: number): void {
    const left = AppConfig.CHART_PADDING_LEFT;
    const right = w - AppConfig.CHART_PADDING_RIGHT;
    const top = AppConfig.CHART_PADDING_TOP;
    const bottom = h - AppConfig.CHART_PADDING_BOTTOM;

    // 水平网格线 + Y 轴刻度标签（5 条）
    const yLines = 5;
    ctx.strokeStyle = AppConfig.GRID_COLOR;
    ctx.lineWidth = 0.5;
    ctx.fillStyle = AppConfig.AXIS_TEXT_COLOR;
    ctx.font = '10px sans-serif';
    ctx.textAlign = 'right';

    for (let i = 0; i <= yLines; i++) {
      const y = top + (i / yLines) * (bottom - top);
      const value = maxVal - (i / yLines) * (maxVal - minVal);

      // 网格线
      ctx.beginPath();
      ctx.moveTo(left, y);
      ctx.lineTo(right, y);
      ctx.stroke();

      // Y 轴标签
      let labelText: string;
      if (Math.abs(value) >= 1000) {
        labelText = value.toFixed(0);
      } else if (Math.abs(value) >= 100) {
        labelText = value.toFixed(1);
      } else {
        labelText = value.toFixed(2);
      }
      ctx.fillText(labelText, left - 6, y + 3);
    }

    // 垂直网格线 + X 轴时间标签
    const xLines = Math.min(totalPoints - 1, 5);
    ctx.textAlign = 'center';

    if (xLines > 0 && totalPoints > 0) {
      for (let i = 0; i <= xLines; i++) {
        const dataIdx = Math.round((i / xLines) * (totalPoints - 1));
        const x = this.xPixel(dataIdx, totalPoints);

        // 垂直网格线
        ctx.strokeStyle = AppConfig.GRID_COLOR;
        ctx.lineWidth = 0.5;
        ctx.beginPath();
        ctx.moveTo(x, top);
        ctx.lineTo(x, bottom);
        ctx.stroke();

        // X 轴时间标签
        if (dataIdx < this.timeLabels.length) {
          ctx.fillStyle = AppConfig.AXIS_TEXT_COLOR;
          ctx.font = '9px sans-serif';
          ctx.fillText(this.timeLabels[dataIdx], x, bottom + 14);
        }
      }
    }

    // 坐标轴线
    ctx.strokeStyle = '#2A4A6B';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(left, top);
    ctx.lineTo(left, bottom);
    ctx.lineTo(right, bottom);
    ctx.stroke();
  }

  /**
   * 绘制平滑折线（贝塞尔曲线）
   */
  private drawSmoothLine(ctx: CanvasRenderingContext2D, points: ChartPoint[], color: string): void {
    if (points.length < 2) {
      return;
    }

    // 绘制折线下方的渐变填充区域
    ctx.beginPath();
    ctx.moveTo(points[0].x, points[0].y);
    for (let i = 1; i < points.length; i++) {
      const cpX = (points[i - 1].x + points[i].x) / 2;
      ctx.bezierCurveTo(cpX, points[i - 1].y, cpX, points[i].y, points[i].x, points[i].y);
    }
    ctx.strokeStyle = color;
    ctx.lineWidth = 2;
    ctx.stroke();

    // 绘制折线下方的半透明填充
    const bottom = this.canvasHeight - AppConfig.CHART_PADDING_BOTTOM;
    ctx.lineTo(points[points.length - 1].x, bottom);
    ctx.lineTo(points[0].x, bottom);
    ctx.closePath();

    // 使用半透明渐变填充
    const gradient = ctx.createLinearGradient(0, AppConfig.CHART_PADDING_TOP, 0, bottom);
    gradient.addColorStop(0, this.hexToRgba(color, 0.15));
    gradient.addColorStop(1, this.hexToRgba(color, 0.02));
    ctx.fillStyle = gradient;
    ctx.fill();
  }

  /**
   * 绘制数据点圆圈
   */
  private drawDataPoints(ctx: CanvasRenderingContext2D, points: ChartPoint[], color: string): void {
    for (let i = 0; i < points.length; i++) {
      // 只绘制最后几个点的圆圈，避免视觉混乱
      if (i >= points.length - 3) {
        ctx.beginPath();
        ctx.arc(points[i].x, points[i].y, 3, 0, Math.PI * 2);
        ctx.fillStyle = color;
        ctx.fill();
        ctx.strokeStyle = '#FFFFFF';
        ctx.lineWidth = 1;
        ctx.stroke();
      }
    }
  }

  /**
   * 绘制告警三角形标记
   * 红色实心倒三角形（▼），绘制在数据点正上方
   */
  private drawAlarmMarkers(ctx: CanvasRenderingContext2D, points: ChartPoint[]): void {
    for (let i = 0; i < points.length; i++) {
      if (points[i].isAlarm) {
        const px = points[i].x;
        const py = points[i].y;

        ctx.beginPath();
        ctx.moveTo(px, py - 14);     // 顶点
        ctx.lineTo(px - 8, py - 2);  // 左下
        ctx.lineTo(px + 8, py - 2);  // 右下
        ctx.closePath();
        ctx.fillStyle = AppConfig.ALARM_COLOR;
        ctx.fill();
      }
    }
  }

  /**
   * HEX 颜色转 RGBA 字符串
   */
  private hexToRgba(hex: string, alpha: number): string {
    const r = parseInt(hex.slice(1, 3), 16);
    const g = parseInt(hex.slice(3, 5), 16);
    const b = parseInt(hex.slice(5, 7), 16);
    return `rgba(${r}, ${g}, ${b}, ${alpha})`;
  }

  build() {
    Canvas(this.ctx)
      .width('100%')
      .height('100%')
      .backgroundColor(AppConfig.CARD_BG_COLOR)
      .onReady(() => {
        // Canvas 就绪后获取尺寸并绘制
        this.canvasWidth = this.ctx.width;
        this.canvasHeight = this.ctx.height;
        this.drawChart();
      })
      .onAreaChange((_oldValue: Area, newValue: Area) => {
        const newW = newValue.width as number;
        const newH = newValue.height as number;
        if (newW > 0 && newH > 0) {
          this.canvasWidth = newW;
          this.canvasHeight = newH;
          this.drawChart();
        }
      })
  }
}
