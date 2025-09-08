import router from '@ohos.router';
import { rdbStore } from '../entryability/EntryAbility';
import relationalStore from '@ohos.data.relationalStore';
import { Activity } from './Index';

@Entry
@Component
struct RunningDetailPage {
  @State activities: Activity[] = [];
  @State date: string = '';
  @State hourlyDistance: number[] = Array(24).fill(0);
  @State hourlySteps: number[] = Array(24).fill(0);
  @State selectedTab: string = '周';
  @State weeklyDistance: number[] = Array(7).fill(0);
  @State weeklySteps: number[] = Array(7).fill(0);
  @State weeklyDuration: number[] = Array(7).fill(0);
  @State monthlyDistance: number[] = [];
  @State monthlySteps: number[] = [];
  @State monthlyDuration: number[] = [];
  private xAxisHours: string[] = ['0', '6', '12', '18','23'];
  private xAxisDays: string[] = ['一', '二', '三', '四', '五', '六', '日'];
  private xAxisMonth: string[] = [];
  private scroller = new Scroller();

  async aboutToAppear() {
    this.date = new Date().toISOString().split('T')[0];
    await this.loadRunningData();
    this.calcWeeklyData();
    this.calcMonthlyData();
  }

  private async loadRunningData() {
    const userId = AppStorage.get<number>('userId') ?? 1;
    if (!rdbStore) {
      console.error('数据库未初始化');
      return;
    }
    let predicates = new relationalStore.RdbPredicates('activities');
    predicates.equalTo('user_id', userId);
    predicates.equalTo('activity_type', '跑步训练');
    const resultSet = await rdbStore.query(predicates);
    const activities: Activity[] = [];
    while (resultSet.goToNextRow()) {
      const activity: Activity = {
        activity_id: resultSet.getLong(resultSet.getColumnIndex('activity_id')),
        user_id: resultSet.getLong(resultSet.getColumnIndex('user_id')),
        activity_type: resultSet.getString(resultSet.getColumnIndex('activity_type')),
        start_time: resultSet.getString(resultSet.getColumnIndex('start_time')),
        end_time: resultSet.getString(resultSet.getColumnIndex('end_time')),
        duration_minutes: resultSet.getLong(resultSet.getColumnIndex('duration_minutes')),
        distance_km: resultSet.getDouble(resultSet.getColumnIndex('distance_km')),
        calories_burned: resultSet.getLong(resultSet.getColumnIndex('calories_burned')),
        steps_count: resultSet.getLong(resultSet.getColumnIndex('steps_count')),
        elevation_gain_meters: resultSet.getLong(resultSet.getColumnIndex('elevation_gain_meters')),
        description: resultSet.getString(resultSet.getColumnIndex('description')),
        walking_pace: resultSet.getDouble(resultSet.getColumnIndex('walking_pace')),
        running_pace: resultSet.getDouble(resultSet.getColumnIndex('running_pace')),
        cycling_pace: resultSet.getDouble(resultSet.getColumnIndex('cycling_pace'))
      };
      activities.push(activity);
    }
    resultSet.close();
    this.activities = activities;
    this.calcHourlyData();
  }

  private calcHourlyData() {
    // 只统计今天的跑步训练
    const today = this.date;
    const distArr: number[] = Array(24).fill(0);
    const stepsArr: number[] = Array(24).fill(0);
    this.activities.forEach(act => {
      if (act.start_time.substring(0, 10) === today) {
        const hour = Number(act.start_time.substring(11, 13));
        distArr[hour] += act.distance_km || 0;
        stepsArr[hour] += act.steps_count || 0;
      }
    });
    this.hourlyDistance = distArr;
    this.hourlySteps = stepsArr;
  }

  private calcWeeklyData() {
    // 统计本周每天的跑步距离、步数和用时
    const now = new Date(this.date);
    const weekDay = now.getDay() === 0 ? 7 : now.getDay(); // 周日为7
    const monday = new Date(now);
    monday.setDate(now.getDate() - weekDay + 1);
    const distArr: number[] = Array(7).fill(0);
    const stepsArr: number[] = Array(7).fill(0);
    const durationArr: number[] = Array(7).fill(0);
    this.activities.forEach(act => {
      const actDate = new Date(act.start_time.substring(0, 10));
      for (let i = 0; i < 7; i++) {
        const d = new Date(monday);
        d.setDate(monday.getDate() + i);
        if (actDate.getFullYear() === d.getFullYear() && actDate.getMonth() === d.getMonth() && actDate.getDate() === d.getDate()) {
          distArr[i] += act.distance_km || 0;
          stepsArr[i] += act.steps_count || 0;
          durationArr[i] += act.duration_minutes || 0;
        }
      }
    });
    this.weeklyDistance = distArr;
    this.weeklySteps = stepsArr;
    this.weeklyDuration = durationArr;
  }

  private calcMonthlyData() {
    // 统计本月每天的跑步距离、步数和用时
    const now = new Date(this.date);
    const year = now.getFullYear();
    const month = now.getMonth();
    const daysInMonth = new Date(year, month + 1, 0).getDate();
    const distArr: number[] = Array(daysInMonth).fill(0);
    const stepsArr: number[] = Array(daysInMonth).fill(0);
    const durationArr: number[] = Array(daysInMonth).fill(0);
    for (let i = 0; i < daysInMonth; i++) {
      this.xAxisMonth[i] = (i + 1).toString();
    }
    this.activities.forEach(act => {
      const actDate = new Date(act.start_time.substring(0, 10));
      if (actDate.getFullYear() === year && actDate.getMonth() === month) {
        const day = actDate.getDate() - 1;
        distArr[day] += act.distance_km || 0;
        stepsArr[day] += act.steps_count || 0;
        durationArr[day] += act.duration_minutes || 0;
      }
    });
    this.monthlyDistance = distArr;
    this.monthlySteps = stepsArr;
    this.monthlyDuration = durationArr;
  }

  build() {
    Column() {
      // 顶部返回栏和标题
      Column() {
        Row() {
          Image($r('app.media.icon_back'))
            .width(28)
            .height(28)
            .onClick(() => {
              router.back();
            });
          Text('摘要')
            .fontColor('#AFFF2F')
            .fontSize(18)
            .fontWeight('medium')
            .margin({ left: 8 });
        }
        .width("100%")
        .justifyContent(FlexAlign.Start)
        .margin({ top: 32, left: 16 });

        // 主标题和副标题
        Row() {
          Text('跑步')
            .fontSize(30)
            .fontWeight('bold')
            .fontColor('#FFFFFF')
            .margin({ top: 16 });
          Text('今天')
            .fontSize(15)
            .fontColor('#999999')
            .margin({ top: 25, left: 7 });
        }
        .justifyContent(FlexAlign.Start)
        .width("100%")
        .margin({ left: 15, top: 5 });
      }
      .width("100%")
      .alignItems(HorizontalAlign.Start)

      // Tab栏（周/月）
      Row() {
        Button('周')
          .width(60)
          .height(30)
          .fontSize(18)
          .fontColor(this.selectedTab === '周' ? '#FFFFFF' : '#999999')
          .backgroundColor(this.selectedTab === '周' ? '#333333' : 'transparent')
          .borderRadius(8)
          .borderWidth(0)
          .onClick(() => {
            this.selectedTab = '周';
            this.calcWeeklyData();
          });
        Button('月')
          .width(60)
          .height(30)
          .fontSize(18)
          .fontColor(this.selectedTab === '月' ? '#FFFFFF' : '#999999')
          .backgroundColor(this.selectedTab === '月' ? '#333333' : 'transparent')
          .borderRadius(8)
          .borderWidth(0)
          .margin({ left: 8 })
          .onClick(() => {
            this.selectedTab = '月';
            this.calcMonthlyData();
          });
      }
      .margin({ top: 10, left: 16, bottom: 5 })
      .width('100%')

      // 周tab内容
      if (this.selectedTab === '周') {
        // 距离柱状图卡片
        Column() {
          Row() {
            Text('距离')
              .fontColor('#CCCCCC')
              .fontSize(16);
            Row() {
              Text(`${this.weeklyDistance.reduce((a, b) => a + b, 0).toFixed(2)}`)
                .fontSize(24)
                .fontColor('#1CB0F6')
                .fontWeight('bold');
              Text('公里')
                .fontSize(16)
                .fontColor('#1CB0F6')
                .margin({ left: 4, top: 4 });
            }
            .margin({ left: 20 })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
          .margin({ left: 20, top: 10, bottom: 8 });

          Stack() {
            Column() {
              Text('10.0').fontSize(12).fontColor('#666666');
              Blank().height(60);
              Text('5.0').fontSize(12).fontColor('#666666');
              Blank().height(60);
              Text('0').fontSize(12).fontColor('#666666');
            }
            .margin({ left: 12, bottom: 0 })
            .position({ x: 0, y: 9 });

            Column() {
              Scroll(this.scroller) {
                Row() {
                  ForEach(this.weeklyDistance, (value: number, idx: number) => {
                    Column() {
                      Blank().height(100 - value * 100 / 10.0);
                      Rect()
                        .width(30)
                        .height(Math.max(value * 100 / 10.0, 2))
                        .fill('#1CB0F6')
                        .borderRadius(4)
                    }
                    .width(44)
                    .height(100)
                  })
                }
                .height(100)
                .width('100%')
              }
              .scrollable(ScrollDirection.Horizontal)
              .height(100)
              .width('100%')

              Row() {
                ForEach(this.xAxisDays, (day: string) => {
                  Text(`周${day}`)
                    .fontSize(12)
                    .fontColor('#666666')
                    .textAlign(TextAlign.Start)
                    .margin({ left: 0, right: 0, bottom: 0 })
                    .width(46.5)
                })
              }
              .width('100%')
              .padding({ bottom: 0 })
              .margin({ top: 0, bottom: 0 })
              .height(20)
            }
            .margin({ left: 40, bottom: 0 })
            .width('calc(100% - 40vp)')
          }
          .alignContent(Alignment.BottomEnd)
          .height('80%')
          .padding({ bottom: 10 })
        }
        .backgroundColor('#232226')
        .borderRadius(20)
        .margin({ left: 12, right: 12, top: 10 })
        .height(230)

        // 用时柱状图卡片
        Column() {
          Row() {
            Text('用时')
              .fontColor('#CCCCCC')
              .fontSize(16);
            Row() {
              Text(`${this.weeklyDuration.reduce((a, b) => a + b, 0)}`)
                .fontSize(24)
                .fontColor('#FFD600')
                .fontWeight('bold');
              Text('分钟')
                .fontSize(16)
                .fontColor('#FFD600')
                .margin({ left: 4, top: 4 });
            }
            .margin({ left: 20 })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
          .margin({ left: 20, top: 10, bottom: 8 });

          Stack() {
            Column() {
              Text('120').fontSize(12).fontColor('#666666');
              Blank().height(60);
              Text('60').fontSize(12).fontColor('#666666');
              Blank().height(60);
              Text('0').fontSize(12).fontColor('#666666');
            }
            .margin({ left: 12, bottom: 0 })
            .position({ x: 0, y: 9 });

            Column() {
              Scroll(this.scroller) {
                Row() {
                  ForEach(this.weeklyDuration, (value: number, idx: number) => {
                    Column() {
                      Blank().height(100 - value * 100 / 120);
                      Rect()
                        .width(30)
                        .height(Math.max(value * 100 / 120, 2))
                        .fill('#FFD600')
                        .borderRadius(4)
                    }
                    .width(44)
                    .height(100)
                  })
                }
                .height(100)
                .width('100%')
              }
              .scrollable(ScrollDirection.Horizontal)
              .height(100)
              .width('100%')

              Row() {
                ForEach(this.xAxisDays, (day: string) => {
                  Text(`周${day}`)
                    .fontSize(12)
                    .fontColor('#666666')
                    .textAlign(TextAlign.Start)
                    .margin({ left: 0, right: 0, bottom: 0 })
                    .width(46.5)
                })
              }
              .width('100%')
              .padding({ bottom: 0 })
              .margin({ top: 0, bottom: 0 })
              .height(20)
            }
            .margin({ left: 40, bottom: 0 })
            .width('calc(100% - 40vp)')
          }
          .alignContent(Alignment.BottomEnd)
          .height('80%')
          .padding({ bottom: 10 })
        }
        .backgroundColor('#232226')
        .borderRadius(20)
        .margin({ left: 12, right: 12, top: 20 })
        .height(230)
      }
      // 月tab内容
      if (this.selectedTab === '月') {
        // 距离柱状图卡片
        Column() {
          Row() {
            Text('距离')
              .fontColor('#CCCCCC')
              .fontSize(16);
            Row() {
              Text(`${this.monthlyDistance.reduce((a, b) => a + b, 0).toFixed(2)}`)
                .fontSize(24)
                .fontColor('#1CB0F6')
                .fontWeight('bold');
              Text('公里')
                .fontSize(16)
                .fontColor('#1CB0F6')
                .margin({ left: 4, top: 4 });
            }
            .margin({ left: 20 })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
          .margin({ left: 20, top: 10, bottom: 8 });

          Stack() {
            Column() {
              Text('10.0').fontSize(12).fontColor('#666666');
              Blank().height(60);
              Text('5.0').fontSize(12).fontColor('#666666');
              Blank().height(60);
              Text('0').fontSize(12).fontColor('#666666');
            }
            .margin({ left: 12, bottom: 0 })
            .position({ x: 0, y: 9 });

            Column() {
              Scroll(this.scroller) {
                Row() {
                  ForEach(this.monthlyDistance, (value: number, idx: number) => {
                    Column() {
                      Blank().height(100 - value * 100 / 8.6);
                      Rect()
                        .width(5)
                        .height(Math.max(value * 100 / 8.6, 2))
                        .fill('#1CB0F6')
                        .borderRadius(4)
                    }
                    .width(10)
                    .height(100)
                  })
                }
                .height(100)
                .width('100%')
              }
              .scrollable(ScrollDirection.Horizontal)
              .height(100)
              .width('100%')

              Row() {
                ForEach(this.xAxisMonth, (day: string, idx: number) => {
                  if ([0, 7, 14, 21, 28].includes(idx)) {
                    Text(`${day}`)
                      .fontSize(13)
                      .fontColor('#666666')
                      .textAlign(TextAlign.Start)
                      .margin({ left: 0, right: 0, bottom: 0 })
                      .width(69)
                  }
                })
              }
              .width('100%')
              .padding({ bottom: 0 })
              .margin({ top: 0, bottom: 0 })
              .height(20)
            }
            .margin({ left: 40, bottom: 0 })
            .width('calc(100% - 40vp)')
          }
          .alignContent(Alignment.BottomEnd)
          .height('80%')
          .padding({ bottom: 10 })
        }
        .backgroundColor('#232226')
        .borderRadius(20)
        .margin({ left: 12, right: 12, top: 10 })
        .height(230)

        // 用时柱状图卡片
        Column() {
          Row() {
            Text('用时')
              .fontColor('#CCCCCC')
              .fontSize(16);
            Row() {
              Text(`${this.monthlyDuration.reduce((a, b) => a + b, 0)}`)
                .fontSize(24)
                .fontColor('#FFD600')
                .fontWeight('bold');
              Text('分钟')
                .fontSize(16)
                .fontColor('#FFD600')
                .margin({ left: 4, top: 4 });
            }
            .margin({ left: 20 })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
          .margin({ left: 20, top: 10, bottom: 8 });

          Stack() {
            Column() {
              Text('120').fontSize(12).fontColor('#666666');
              Blank().height(60);
              Text('60').fontSize(12).fontColor('#666666');
              Blank().height(60);
              Text('0').fontSize(12).fontColor('#666666');
            }
            .margin({ left: 12, bottom: 0 })
            .position({ x: 0, y: 9 });

            Column() {
              Scroll(this.scroller) {
                Row() {
                  ForEach(this.monthlyDuration, (value: number, idx: number) => {
                    Column() {
                      Blank().height(100 - value * 100 / 120);
                      Rect()
                        .width(5)
                        .height(Math.max(value * 100 / 120, 2))
                        .fill('#FFD600')
                        .borderRadius(4)
                    }
                    .width(10)
                    .height(100)
                  })
                }
                .height(100)
                .width('100%')
              }
              .scrollable(ScrollDirection.Horizontal)
              .height(100)
              .width('100%')

              Row() {
                ForEach(this.xAxisMonth, (day: string, idx: number) => {
                  if ([0, 7, 14, 21, 28].includes(idx)) {
                    Text(`${day}`)
                      .fontSize(13)
                      .fontColor('#666666')
                      .textAlign(TextAlign.Start)
                      .margin({ left: 0, right: 0, bottom: 0 })
                      .width(69)
                  }
                })
              }
              .width('100%')
              .padding({ bottom: 0 })
              .margin({ top: 0, bottom: 0 })
              .height(20)
            }
            .margin({ left: 40, bottom: 0 })
            .width('calc(100% - 40vp)')
          }
          .alignContent(Alignment.BottomEnd)
          .height('80%')
          .padding({ bottom: 10 })
        }
        .backgroundColor('#232226')
        .borderRadius(20)
        .margin({ left: 12, right: 12, top: 20 })
        .height(230)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000');
  }
} 