import router from '@ohos.router';
import { rdbStore } from '../entryability/EntryAbility';
import { Activity, UserProfile } from './Index';
import relationalStore from '@ohos.data.relationalStore';

@Entry
@Component
struct ActivityDetailPage {
  @State date: string = '';
  @State activities: Activity[] = [];
  @State userProfile: UserProfile | null = null;
  @State selectedTab: string = '日';
  @State hourlySteps: number[] = Array(24).fill(0);
  @State weeklySteps: number[] = Array(7).fill(0);
  @State monthlySteps: number[] = [];
  private xAxisHours: string[] = ['0', '6', '12', '18','23'];
  private xAxisDays: string[] = ['一', '二', '三', '四', '五', '六', '日'];
  private xAxisMonth: string[] = [];
  private scroller = new Scroller();

  async onPageShow(): Promise<void> {
    await this.loadData();
    this.calcHourlyData();
    this.calcWeeklyData();
    this.calcMonthlyData();
  }

  async loadData(): Promise<void> {
    this.date = new Date().toISOString().split('T')[0];
    const userId = AppStorage.get<number>('userId');
    console.info("获取用户id：" + userId);
    
    if (userId !== undefined && rdbStore) {
      try {
        let userPredicates = new relationalStore.RdbPredicates('user_profile');
        userPredicates.equalTo('user_id', userId);
        const userResultSet = await rdbStore.query(userPredicates);
        if (userResultSet.goToFirstRow()) {
          this.userProfile = {
            user_id: userResultSet.getLong(userResultSet.getColumnIndex('user_id')),
            username: userResultSet.getString(userResultSet.getColumnIndex('username')),
            daily_calorie_goal: userResultSet.getLong(userResultSet.getColumnIndex('daily_calorie_goal')),
            created_at: userResultSet.getString(userResultSet.getColumnIndex('created_at'))
          };
        }
        console.info('用户数据:', JSON.stringify(this.userProfile, null, 2))
        userResultSet.close();

        let activityPredicates = new relationalStore.RdbPredicates('activities');
        activityPredicates.equalTo('user_id', userId);
        const activityResultSet = await rdbStore.query(activityPredicates);
        const fetchedActivities: Activity[] = [];
        while (activityResultSet.goToNextRow()) {
          const activity: Activity = {
            activity_id: activityResultSet.getLong(activityResultSet.getColumnIndex('activity_id')),
            user_id: activityResultSet.getLong(activityResultSet.getColumnIndex('user_id')),
            activity_type: activityResultSet.getString(activityResultSet.getColumnIndex('activity_type')),
            start_time: activityResultSet.getString(activityResultSet.getColumnIndex('start_time')),
            end_time: activityResultSet.getString(activityResultSet.getColumnIndex('end_time')),
            duration_minutes: activityResultSet.getLong(activityResultSet.getColumnIndex('duration_minutes')),
            distance_km: activityResultSet.getDouble(activityResultSet.getColumnIndex('distance_km')),
            calories_burned: activityResultSet.getLong(activityResultSet.getColumnIndex('calories_burned')),
            steps_count: activityResultSet.getLong(activityResultSet.getColumnIndex('steps_count')),
            elevation_gain_meters: activityResultSet.getLong(activityResultSet.getColumnIndex('elevation_gain_meters')),
            description: activityResultSet.getString(activityResultSet.getColumnIndex('description')),
            walking_pace: activityResultSet.getDouble(activityResultSet.getColumnIndex('walking_pace')),
            running_pace: activityResultSet.getDouble(activityResultSet.getColumnIndex('running_pace')),
            cycling_pace: activityResultSet.getDouble(activityResultSet.getColumnIndex('cycling_pace'))
          };
          fetchedActivities.push(activity);
        }
        this.activities = fetchedActivities;
        activityResultSet.close();

        // 添加活动数据日志
        console.info('活动数据条数:', this.activities.length);
        console.info('活动数据示例:', JSON.stringify(this.activities.slice(0, 1), null, 2));
        
        // 添加图表相关数据日志
        const selectedDate: string = this.date;
        console.info('当前选中日期:', selectedDate);
        console.info('当日卡路里数据:', this.getCalories(selectedDate));
        
      } catch (e) {
        console.error('ActivityDetailPage: 加载数据失败', JSON.stringify(e));
      }
    } else {
      console.warn('ActivityDetailPage: 未接收到user_id或rdbStore未准备好。请确保从Index或Summary页面传递了user_id。');
    }

    this.calcHourlyData();
    this.calcWeeklyData();
    this.calcMonthlyData();
  }

  private calcHourlyData() {
    const today = this.date;
    const stepsArr: number[] = Array(24).fill(0);
    this.activities.forEach(act => {
      if (act.start_time.substring(0, 10) === today && act.activity_type === '步行训练') {
        const hour = Number(act.start_time.substring(11, 13));
        stepsArr[hour] += act.steps_count || 0;
      }
    });
    this.hourlySteps = stepsArr;
  }

  private calcWeeklyData() {
    const now = new Date(this.date);
    const weekDay = now.getDay() === 0 ? 7 : now.getDay();
    const monday = new Date(now);
    monday.setDate(now.getDate() - weekDay + 1);
    const stepsArr: number[] = Array(7).fill(0);
    this.activities.forEach(act => {
      if (act.activity_type === '步行训练') {
        const actDate = new Date(act.start_time.substring(0, 10));
        for (let i = 0; i < 7; i++) {
          const d = new Date(monday);
          d.setDate(monday.getDate() + i);
          if (actDate.getFullYear() === d.getFullYear() && actDate.getMonth() === d.getMonth() && actDate.getDate() === d.getDate()) {
            stepsArr[i] += act.steps_count || 0;
          }
        }
      }
    });
    this.weeklySteps = stepsArr;
  }

  private calcMonthlyData() {
    const now = new Date(this.date);
    const year = now.getFullYear();
    const month = now.getMonth();
    const daysInMonth = new Date(year, month + 1, 0).getDate();
    const stepsArr: number[] = Array(daysInMonth).fill(0);
    for (let i = 0; i < daysInMonth; i++) {
      this.xAxisMonth[i] = (i + 1).toString();
    }
    this.activities.forEach(act => {
      if (act.activity_type === '步行训练') {
        const actDate = new Date(act.start_time.substring(0, 10));
        if (actDate.getFullYear() === year && actDate.getMonth() === month) {
          const day = actDate.getDate() - 1;
          stepsArr[day] += act.steps_count || 0;
        }
      }
    });
    this.monthlySteps = stepsArr;
  }

  private getWeekDates(startOfWeek: number = 1): string[] {
    const today = new Date();
    const week: string[] = [];
    const day = today.getDay(); // 当前是星期几（0-6）

    // 计算本周第一天的日期
    const firstDayOfWeek = new Date(today);
    firstDayOfWeek.setDate(today.getDate() - ((day - startOfWeek + 7) % 7));

    // 生成本周7天的日期
    for (let i = 0; i < 7; i++) {
      const d = new Date(firstDayOfWeek);
      d.setDate(firstDayOfWeek.getDate() + i);
      week.push(d.toISOString().split('T')[0]);
    }

    return week;
  }

  private getFormattedDate(dateString: string): string {
    const date = new Date(dateString);
    const year = date.getFullYear();
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    return `${year}年${month}月${day}日`;
  }

  private getCalories(date: string): number {
    return this.activities
      .filter((a: Activity) => a.start_time.substring(0, 10) === date)
      .reduce((sum: number, a: Activity) => sum + (a.calories_burned || 0), 0);
  }

  private getSteps(date: string): number {
    return this.activities
      .filter((a: Activity) => a.start_time.substring(0, 10) === date && a.activity_type === '步行训练')
      .reduce((sum: number, a: Activity) => sum + (a.steps_count || 0), 0);
  }

  private getWalkingDistance(date: string): number {
    return this.activities
      .filter((a: Activity) => a.start_time.substring(0, 10) === date && a.activity_type === '步行训练')
      .reduce((sum: number, a: Activity) => sum + (a.distance_km || 0), 0);
  }

  private getRunningDistance(date: string): number {
    return this.activities
      .filter((a: Activity) => a.start_time.substring(0, 10) === date && a.activity_type === '跑步训练')
      .reduce((sum: number, a: Activity) => sum + (a.distance_km || 0), 0);
  }

  private getCyclingDistance(date: string): number {
    return this.activities
      .filter((a: Activity) => a.start_time.substring(0, 10) === date && a.activity_type === '单车训练')
      .reduce((sum: number, a: Activity) => sum + (a.distance_km || 0), 0);
  }

  private getElevation(date: string): number {
    return this.activities
      .filter((a: Activity) => a.start_time.substring(0, 10) === date)
      .reduce((sum: number, a: Activity) => sum + (a.elevation_gain_meters || 0), 0);
  }

  private getDailyGoal(): number {
    return this.userProfile?.daily_calorie_goal ?? 1000;
  }



  build() {
    Scroll() {
      Column() {
        Row() {
          Row() {
            Image($r('app.media.icon_back'))
              .width(28)
              .height(28)
              .onClick(() => {
                router.back();
              });
            Text('摘要')
              .fontSize(22)
              .fontColor('#ff63e71a')
              .fontWeight(FontWeight.Bold)
              .alignSelf(ItemAlign.Center)
              .margin({ left: 4 });
          }
          .alignItems(VerticalAlign.Center)

          Blank()

          Text(this.getFormattedDate(this.date) + ' 今天')
            .fontSize(18)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Bold)
            .alignSelf(ItemAlign.Center)
        }
        .width('100%')
        .height(50)

        // 顶部周切换小圆环
        Row() {
          ForEach(this.getWeekDates(), (date: string, idx: number) => {
            Column() {
              Text(['一','二','三','四','五','六','日'][idx])
                .fontColor('#FFFFFF')
              Text('') // 占位，防止类型推断错误
              Stack() {
                Progress({ value: this.getCalories(date), total: this.getDailyGoal(), style: ProgressStyle.Ring })
                  .color('#FF4081')
                  .backgroundColor('#ff737373')
                  .width(36)
                  .height(36)
                  .style({ strokeWidth: 6 })
                  .onClick(() => {
                    this.date = date;
                    this.calcHourlyData();
                  });
              }
            }
            .margin({ right: 8 });
          });
        }
        .margin({ top: 20, bottom: 10 })
        .justifyContent(FlexAlign.Center);

        // 主圆环
        Stack() {
          Progress({ value: this.getCalories(this.date), total: this.getDailyGoal(), style: ProgressStyle.Ring })
            .color('#FF4081')
            .width(200)
            .height(200)
            .style({ strokeWidth: 32 });
          Column() {
            Text('活动')
              .fontColor('#FFFFFF')
            Text(`${this.getCalories(this.date)}/${this.getDailyGoal()} 千卡`)
              .fontColor('#FFFFFF')
          }
          .justifyContent(FlexAlign.Center)
        }
        .width('100%')
        .padding(20)
        .backgroundColor('#333333')
        .borderRadius(15)
        .margin({ bottom: 20 });

        // 千卡柱状图（日视图）
        Column() {
          Row() {
            Image($r('app.media.icon_trend'))
              .width(24)
              .height(24)
              .margin({ left: 10, bottom: 8 });
            Text('今日消耗千卡')
              .fontColor('#FFFFFF')
              .margin({ left: 8, bottom: 8 });
          }
          .width('100%')
          .margin({ left: 10, top: 0, bottom: 0 });
          // 柱状图容器
          Stack() {
            // y轴刻度
            Column() {
              Text('200')
                .fontColor('#FFFFFF')
              Blank().height(60)
              Text('100')
                .fontColor('#FFFFFF')
              Blank().height(48)
              Text('0')
                .fontColor('#FFFFFF')
            }
            .margin({ left: 12, bottom: 0 })
            .position({ x: 0, y: 9 });
            // 柱状图本体
            Column() {
              Scroll(this.scroller) {
                Row() {
                  ForEach(Array(24).fill(0).map((_: number, hour: number) => this.activities.filter((a: Activity) => a.start_time.substring(0, 10) === this.date && Number(a.start_time.substring(11, 13)) === hour).reduce((sum, a) => sum + (a.calories_burned || 0), 0)), (value: number, idx: number) => {
                    Column() {
                      Blank().height(100 - value * 100 / 200)
                      Rect()
                        .width(8)
                        .height(Math.max(value * 100 / 200, 2))
                        .fill('#fffa0f34')
                        .borderRadius(4)
                    }
                    .width(14)
                    .height(100)
                  })
                }
                .height(100)
                .width('100%')
              }
              .scrollable(ScrollDirection.Horizontal)
              .height(100)
              .width('100%')
              // x轴刻度
              Row() {
                ForEach(['0','6','12','18','23'], (hour: string) => {
                  Text(`${hour}时`)
                    .fontColor('#FFFFFF')
                    .width(60)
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

        // 详细数据 - 步数和爬升高度(米)
        Row() {
          Column() {
            Text('步数')
              .fontColor('#999999')
              .fontSize(20);
            Text(`${this.hourlySteps.reduce((a, b) => a + b, 0)}`)
              .fontColor('#FFFFFF')
              .fontSize(22);
          }
          .margin({ right: 30 });
          Column() {
            Text('爬升高度(米)')
              .fontColor('#999999')
              .fontSize(20);
            Text(`${this.activities.filter((a: Activity) => a.start_time.substring(0, 10) === this.date).reduce((sum: number, a: Activity) => sum + (a.elevation_gain_meters || 0), 0)}`)
              .fontColor('#FFFFFF')
              .fontSize(22);
          }
        }
        .margin({ top:10, bottom: 10 })
        .justifyContent(FlexAlign.Center);
        // 详细数据 - 各类距离
        Row() {
          Column() {
            Text('步行距离')
              .fontColor('#999999')
              .fontSize(20);
            Text(`${this.activities.filter((a: Activity) => a.start_time.substring(0, 10) === this.date && a.activity_type === '步行训练').reduce((sum: number, a: Activity) => sum + (a.distance_km || 0), 0).toFixed(2)} 公里`)
              .fontColor('#FFFFFF')
              .fontSize(18);
          }
          .margin({ right: 20 });
          Column() {
            Text('跑步距离')
              .fontColor('#999999')
              .fontSize(20);
            Text(`${this.activities.filter((a: Activity) => a.start_time.substring(0, 10) === this.date && a.activity_type === '跑步训练').reduce((sum: number, a: Activity) => sum + (a.distance_km || 0), 0).toFixed(2)} 公里`)
              .fontColor('#FFFFFF')
              .fontSize(18);
          }
          .margin({ right: 20 });
          Column() {
            Text('单车距离')
              .fontColor('#999999')
              .fontSize(20);
            Text(`${this.activities.filter((a: Activity) => a.start_time.substring(0, 10) === this.date && a.activity_type === '单车训练').reduce((sum: number, a: Activity) => sum + (a.distance_km || 0), 0).toFixed(2)} 公里`)
              .fontColor('#FFFFFF')
              .fontSize(18);
          }
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .margin({ bottom: 20 });

        // 更改目标按钮
        Button('更改目标')
          .fontWeight(FontWeight.Bold)
          .width('100%')
          .height(50)
          .fontSize(23)
          .fontColor('#ffacf305')
          .backgroundColor('#ff313435')
          .borderRadius(15)
          .onClick(() => {
            router.pushUrl({
              url: 'pages/UpdateTarget',
              params: {
                userId: this.userProfile?.user_id
              }
            })
            console.info("跳转到更改目标页面用户Id是:"+this.userProfile?.user_id)
          });
      }
      .width('100%')
      .padding({ left: 16, right: 16,bottom:10 })
      .backgroundColor(Color.Black);
    }
    .width('100%')
    .height('100%')
  }

  aboutToAppear(): void {
    // 如果有需要在aboutToAppear中执行的非数据加载逻辑，可以在这里保留
    // 例如，一次性初始化，不依赖于页面可见性
  }
}
