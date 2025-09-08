import { UserProfile, Activity, Award, UserAward } from './Index';
import { CommonConstants } from '../common/CommonConstants';
import router from '@ohos.router'; // 导入路由模块
import prompt from '@ohos.prompt';

// 定义统计数据的接口
interface ActivityStats {
  type: string;
  count: number;
}

interface DurationStats {
  type: string;
  duration: number;
}

interface DistanceStats {
  type: string;
  distance: number;
}

interface MostPersistentAwardResult {
  award?: Award;
  userAward?: UserAward;
}

// 新增：奖章简要信息类型
interface MedalSimpleInfo {
  image: string;
  name: string;
  desc: string;
  progress: number;
  target: number;
  unit: string;
  isEarned: boolean;
  earnedDate?: string;
}

// 定义对象字面量接口
interface StatsEntry {
  type: string;
  value: number;
}

@Component
export struct SummaryPage {
  @Prop userProfiles: UserProfile[] = [];
  @Prop activities: Activity[] = [];
  @Prop awards: Award[] = [];
  @Prop userAwards: UserAward[] = [];

  @State currentUser: UserProfile | null = null;
  @State currentActivity: Activity | null = null;
  @State currentAward: Award | null = null;
  @State currentUserAward: UserAward | null = null;
  @State nextMedal: MedalSimpleInfo | null = null;
  @State weekSteps: number[] = Array(7).fill(0);
  @State maxStep: number = 3000;
  @State ringScale: number = 1;
  @State ringRipple: string = '#333333';
  @State showRingActionSheet: boolean = false;
  @State stepCardScale: number = 1;
  @State stepCardRipple: string = '#333333';
  @State showStepActionSheet: boolean = false;
  @State runCardScale: number = 1;
  @State runCardRipple: string = '#333333';
  @State showRunActionSheet: boolean = false;
  @State mindCardScale: number = 1;
  @State mindCardRipple: string = '#333333';
  @State showMindActionSheet: boolean = false;
  @State cyclingCardScale: number = 1;
  @State cyclingCardRipple: string = '#333333';
  @State showCyclingActionSheet: boolean = false;
  @State trainCardScale: number = 1;
  @State trainCardRipple: string = '#333333';
  @State showTrainActionSheet: boolean = false;
  @State medalCardScale: number = 1;
  @State medalCardRipple: string = '#333333';
  @State showMedalActionSheet: boolean = false;
  private longPressTimer: number = 0;
  private longPressThreshold: number = 600;
  private xAxisDays: string[] = ['一', '二', '三', '四', '五', '六', '日'];

  // 添加明确的返回类型
  private getCurrentUser(): UserProfile | null {
    return this.currentUser;
  }

  private getCurrentActivity(): Activity | null {
    return this.currentActivity;
  }

  private getCurrentAward(): Award | null {
    return this.currentAward;
  }

  private getCurrentUserAward(): UserAward | null {
    return this.currentUserAward;
  }

  // 修复 any 类型
  private handleUserSelect(user: UserProfile): void {
    this.currentUser = user;
    this.currentActivity = null;
    this.currentAward = null;
    this.currentUserAward = null;
  }

  private handleActivitySelect(activity: Activity): void {
    this.currentActivity = activity;
    this.currentAward = null;
    this.currentUserAward = null;
  }

  private handleAwardSelect(award: Award): void {
    this.currentAward = award;
    this.currentUserAward = null;
  }

  private handleUserAwardSelect(userAward: UserAward): void {
    this.currentUserAward = userAward;
  }

  // 今日消耗卡路里
  private calculateTodayCalories(): number {
    const today = new Date().toISOString().split('T')[0];
    return this.activities
      .filter(activity => activity.start_time.startsWith(today))
      .reduce((sum, activity) => sum + (activity.calories_burned || 0), 0);
  }

  // 今日步数
  private calculateTodaySteps(): number {
    const today = new Date().toISOString().split('T')[0];
    return this.activities
      .filter(activity => activity.start_time.startsWith(today) && activity.activity_type === '步行训练')
      .reduce((sum, activity) => sum + (activity.steps_count || 0), 0);
  }

  // 今日运动时长
  private calculateTodayDuration(): number {
    const today = new Date().toISOString().split('T')[0];
    return this.activities
      .filter(activity => activity.start_time.startsWith(today))
      .reduce((sum, activity) => sum + (activity.duration_minutes || 0), 0);
  }

  // 今日运动距离
  private calculateTodayDistance(): number {
    const today = new Date().toISOString().split('T')[0];
    return this.activities
      .filter(activity => activity.start_time.startsWith(today))
      .reduce((sum, activity) => sum + (activity.distance_km || 0), 0);
  }

  // 获取最近的运动记录
  private getRecentActivities(): Activity[] {
    return this.activities
      .sort((a, b) => new Date(b.start_time).getTime() - new Date(a.start_time).getTime())
      .slice(0, 5);
  }

  // 获取用户的成就（所有已获得奖章）
  private getUserAwards(): Award[] {
    return this.userAwards
      .map(ua => this.awards.find(a => a.award_id === ua.award_id))
      .filter((award) => !!award)
      .map((award) => award as Award);
  }

  // 获取"最坚持奖"及其进度
  private getMostPersistentAward(): MostPersistentAwardResult {
    const mostPersistentAward = this.awards.find(award => award.award_name === '最坚持奖');
    if (mostPersistentAward) {
      const userAward = this.userAwards.find(ua => ua.award_id === mostPersistentAward.award_id);
      return { award: mostPersistentAward, userAward: userAward } as MostPersistentAwardResult;
    }
    return {} as MostPersistentAwardResult;
  }

  // 获取每日卡路里目标
  private getDailyCalorieGoal(): number {
    return this.userProfiles.length > 0 ? this.userProfiles[0].daily_calorie_goal || 0 : 0;
  }

  // 获取本周跑步距离
  private getWeeklyRunningDistance(): number {
    return this.activities
      .filter(act => act.activity_type === '跑步训练')
      .reduce((sum, act) => sum + (act.distance_km || 0), 0);
  }

  // 获取训练与练习状态
  private getTrainingPracticeStatus(): string {
    const trainingActivities = this.activities.filter(act => act.activity_type === '训练与练习');
    if (trainingActivities.length === 0) {
      return '未记录训练与练习。';
    } else {
      return trainingActivities[trainingActivities.length - 1].description || '已记录训练与练习。';
    }
  }

  // 获取正念时间
  private getWeeklyMindfulnessTime(): number {
    return this.activities
      .filter(act => act.activity_type === '正念')
      .reduce((sum, act) => sum + (act.duration_minutes || 0), 0);
  }

  // 获取单车距离
  private getWeeklyCyclingDistance(): number {
    return this.activities
      .filter(act => act.activity_type === '单车训练')
      .reduce((sum, act) => sum + (act.distance_km || 0), 0);
  }

  // 获取用户的运动统计
  private getActivityStats(): ActivityStats[] {
    const stats = new Map<string, number>();
    this.activities.forEach(activity => {
      const count = stats.get(activity.activity_type) || 0;
      stats.set(activity.activity_type, count + 1);
    });
    return Array.from(stats.entries()).map((entry): ActivityStats => {
      return {
        type: entry[0],
        count: entry[1]
      };
    });
  }

  // 获取用户的运动时长统计
  private getDurationStats(): DurationStats[] {
    const stats = new Map<string, number>();
    this.activities.forEach(activity => {
      const duration = stats.get(activity.activity_type) || 0;
      stats.set(activity.activity_type, duration + (activity.duration_minutes || 0));
    });
    return Array.from(stats.entries()).map((entry): DurationStats => {
      return {
        type: entry[0],
        duration: entry[1]
      };
    });
  }

  // 获取用户的运动距离统计
  private getDistanceStats(): DistanceStats[] {
    const stats = new Map<string, number>();
    this.activities.forEach(activity => {
      if (activity.activity_type === '跑步训练') {
        const distance = stats.get(activity.activity_type) || 0;
        stats.set(activity.activity_type, distance + (activity.distance_km || 0));
      }
    });
    return Array.from(stats.entries()).map((entry): DistanceStats => {
      return {
        type: entry[0],
        distance: entry[1]
      };
    });
  }

  // 获取今天的步数
  private getTodaySteps(): number {
    const today = new Date().toISOString().split('T')[0];
    return this.activities
      .filter(act => act.activity_type === '步行训练' && act.start_time.startsWith(today))
      .reduce((sum, act) => sum + (act.steps_count || 0), 0);
  }

  // 新增：获取当天跑步距离
  private calculateTodayRunningDistance(): number {
    const today = new Date().toISOString().split('T')[0];
    return this.activities
      .filter(activity => activity.start_time.startsWith(today) && activity.activity_type === '跑步训练')
      .reduce((sum, activity) => sum + (activity.distance_km || 0), 0);
  }

  // 新增：获取本周每天的跑步距离数组
  private getWeeklyRunningDistanceArray(): number[] {
    const now = new Date();
    const weekDay = now.getDay() === 0 ? 7 : now.getDay();
    const monday = new Date(now);
    monday.setDate(now.getDate() - weekDay + 1);
    const arr: number[] = Array(7).fill(0);
    this.activities.forEach(act => {
      if (act.activity_type === '跑步训练') {
        const actDate = new Date(act.start_time.substring(0, 10));
        for (let i = 0; i < 7; i++) {
          const d = new Date(monday);
          d.setDate(monday.getDate() + i);
          if (actDate.getFullYear() === d.getFullYear() && actDate.getMonth() === d.getMonth() && actDate.getDate() === d.getDate()) {
            arr[i] += act.distance_km || 0;
          }
        }
      }
    });
    return arr;
  }

  // 新增：获取本周每天的正念用时数组
  private getWeeklyMindfulnessDurationArray(): number[] {
    const now = new Date();
    const weekDay = now.getDay() === 0 ? 7 : now.getDay();
    const monday = new Date(now);
    monday.setDate(now.getDate() - weekDay + 1);
    const arr: number[] = Array(7).fill(0);
    this.activities.forEach(act => {
      if (act.activity_type === '正念') {
        const actDate = new Date(act.start_time.substring(0, 10));
        for (let i = 0; i < 7; i++) {
          const d = new Date(monday);
          d.setDate(monday.getDate() + i);
          if (actDate.getFullYear() === d.getFullYear() && actDate.getMonth() === d.getMonth() && actDate.getDate() === d.getDate()) {
            arr[i] += act.duration_minutes || 0;
          }
        }
      }
    });
    return arr;
  }

  // 获取今天的正念时间
  private calculateTodayMindfulnessDuration(): number {
    const today = new Date().toISOString().split('T')[0];
    return this.activities
      .filter(act => act.activity_type === '正念' && act.start_time.startsWith(today))
      .reduce((sum, act) => sum + (act.duration_minutes || 0), 0);
  }

  // 获取本周每天的单车距离数组
  private getWeeklyCyclingDistanceArray(): number[] {
    const now = new Date();
    const weekDay = now.getDay() === 0 ? 7 : now.getDay();
    const monday = new Date(now);
    monday.setDate(now.getDate() - weekDay + 1);
    const arr: number[] = Array(7).fill(0);
    this.activities.forEach(act => {
      if (act.activity_type === '单车训练') {
        const actDate = new Date(act.start_time.substring(0, 10));
        for (let i = 0; i < 7; i++) {
          const d = new Date(monday);
          d.setDate(monday.getDate() + i);
          if (actDate.getFullYear() === d.getFullYear() && actDate.getMonth() === d.getMonth() && actDate.getDate() === d.getDate()) {
            arr[i] += act.distance_km || 0;
          }
        }
      }
    });
    return arr;
  }

  // 获取今天的单车距离
  private calculateTodayCyclingDistance(): number {
    const today = new Date().toISOString().split('T')[0];
    return this.activities
      .filter(act => act.activity_type === '单车训练' && act.start_time.startsWith(today))
      .reduce((sum, act) => sum + (act.distance_km || 0), 0);
  }

  aboutToAppear() {
    this.calcNextMedal();
    this.calcWeekSteps();
    console.info('SummaryPage userProfiles:', JSON.stringify(this.userProfiles));
    console.info('SummaryPage activities:', JSON.stringify(this.activities));
  }

  private calcNextMedal() {
    // 计算即将获得的奖章
    let next: MedalSimpleInfo | null = null;
    let allMedals: MedalSimpleInfo[] = this.awards.map((a): MedalSimpleInfo => {
      let ua = this.userAwards.find((ua) => ua.award_id === a.award_id);
      return {
        image: a.image_path,
        name: a.award_name,
        desc: a.award_description,
        progress: ua ? ua.current_progress : 0,
        target: a.target_value,
        unit: a.target_unit,
        isEarned: ua ? ua.is_earned === 1 : false,
        earnedDate: ua ? ua.earned_date : ''
      };
    });
    let notEarned: MedalSimpleInfo[] = allMedals.filter((m) => !m.isEarned);
    if (notEarned.length > 0) {
      next = notEarned.sort((a, b) => b.progress / b.target - a.progress / a.target)[0];
    }
    this.nextMedal = next;
  }

  private calcWeekSteps() {
    const now = new Date();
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
    this.weekSteps = stepsArr;
    let max = Math.max(...stepsArr, 10000);
    if (max < 10000) max = 10000;
    if (max > 20000) max = 20000;
    this.maxStep = max;
  }

  // 新增：获取最新获得的奖章
  private getLatestMedal(): MedalSimpleInfo | null {
    let allMedals: MedalSimpleInfo[] = this.awards.map((a): MedalSimpleInfo => {
      let ua = this.userAwards.find((ua) => ua.award_id === a.award_id);
      return {
        image: a.image_path,
        name: a.award_name,
        desc: a.award_description,
        progress: ua ? ua.current_progress : 0,
        target: a.target_value,
        unit: a.target_unit,
        isEarned: ua ? ua.is_earned === 1 : false,
        earnedDate: ua ? ua.earned_date : ''
      };
    });
    let earned = allMedals.filter(m => m.isEarned && m.earnedDate).sort((a, b) => (b.earnedDate || '').localeCompare(a.earnedDate || ''));
    return earned.length > 0 ? earned[0] : null;
  }

  private resetCardVisual(card: string) {
    switch(card) {
      case 'ring': this.ringScale = 1; this.ringRipple = '#333333'; break;
      case 'step': this.stepCardScale = 1; this.stepCardRipple = '#333333'; break;
      case 'run': this.runCardScale = 1; this.runCardRipple = '#333333'; break;
      case 'mind': this.mindCardScale = 1; this.mindCardRipple = '#333333'; break;
      case 'cycling': this.cyclingCardScale = 1; this.cyclingCardRipple = '#333333'; break;
      case 'train': this.trainCardScale = 1; this.trainCardRipple = '#333333'; break;
      case 'medal': this.medalCardScale = 1; this.medalCardRipple = '#333333'; break;
    }
  }

  build() {
    Scroll() {
      Stack() {
        Column() {
          // 顶部栏
          Row() {
            Text('摘要')
              .fontSize(30)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White);
            Blank();
            // 用户头像占位符
            Image($r('app.media.icon')) // 修正：使用 'icon.png' 作为资源名
              .width(40)
              .height(40)
              .borderRadius(20)
              .margin({ right: 10 })
              .backgroundColor(Color.Gray)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 10, bottom: 20 })
          .justifyContent(FlexAlign.SpaceBetween);

          // 健身圆环卡片
          Column() {
            Text('健身圆环')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 15 });

            Row() {
              Stack() {
                //外层圆环（背景）
                Progress({ value: this.getDailyCalorieGoal(), total: this.getDailyCalorieGoal(), style: ProgressStyle.Ring })
                  .color('#696969')
                  .width(150)
                  .height(150)
                  .style({ strokeWidth: 25 });

                // 内层圆环（进度）
                Progress({ value: this.calculateTodayCalories(), total: this.getDailyCalorieGoal(), style: ProgressStyle.Ring })
                  .color(Color.Red)
                  .width(150)
                  .height(150)
                  .style({ strokeWidth: 25 });

                // 中间显示文字
                Column() {
                  Text('活动')
                    .fontSize(16)
                    .fontColor(Color.White)
                    .fontWeight(FontWeight.Medium)
                    .margin({ top: 5 });
                  Text(`${this.calculateTodayCalories()}/${this.getDailyCalorieGoal()}千卡`)
                    .fontSize(24)
                    .fontColor(Color.White)
                    .fontWeight(FontWeight.Bold)
                }
                .justifyContent(FlexAlign.Center)
                .alignItems(HorizontalAlign.Center)
              }
              .width('100%');
            }
            .width('100%')
            .justifyContent(FlexAlign.Center);
          }
          .width('100%')
          .padding(20)
          .backgroundColor('#333333')
          .borderRadius(15)
          .margin({ bottom: 20 })
          .scale({ x: this.ringScale, y: this.ringScale })
          .backgroundColor(this.ringRipple)
          .onTouch((event: TouchEvent) => {
            if (event.type === TouchType.Down) {
              this.ringScale = 0.97;
              this.ringRipple = '#444444';
              this.longPressTimer = setTimeout(() => { this.showRingActionSheet = true; }, this.longPressThreshold);
            } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
              this.resetCardVisual('ring');
              clearTimeout(this.longPressTimer);
            }
          })
          .onClick(() => {
            this.ringRipple = '#A88CFF';
            setTimeout(() => {
              this.ringRipple = '#333333';
              AppStorage.setOrCreate('userId', this.userProfiles[0].user_id)
              router.pushUrl({ url: 'pages/ActivityDetailPage' });
            }, 120);
          });

          // 步数 和 跑步 卡片 (并排)
          GridRow({
            columns: 2,
            gutter: CommonConstants.CARD_MARGIN
          }) {
            GridCol({
              span: 1
            }) {
              Column() {
                Row() {
                  Image($r('app.media.icon_steps'))
                    .width(24)
                    .height(24);
                  Text('步数')
                    .fontColor(Color.White)
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                    .margin({ left: 8 });
                  Blank();
                }
                .width('100%');

                Text(`今天`)
                  .fontSize(16)
                  .fontColor(Color.White)
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 10 });
                Text(`${this.calculateTodaySteps()}`)
                  .fontSize(30)
                  .fontWeight(FontWeight.Bold)
                  .alignSelf(ItemAlign.Start)
                  .fontColor('#A88CFF');

                Divider()
                  .strokeWidth(1)
                  .color('#A9A9A9')
                  .margin({ top: 2, bottom: 2 });

                // 美化后的步数周统计柱状图
                Stack() {

                  Column() {
                    Row() {
                      ForEach(this.weekSteps, (value: number, idx: number) => {
                        Column() {
                          Blank().height(55 - value * 55 / 5500);
                          // 条件渲染：当 value 不为 0 时显示文本标签
                          if (value !== 0) {
                            Text(`${value}`)
                              .fontSize(8)
                              .fontColor('#A88CFF')
                              .fontWeight(FontWeight.Bold)
                              .textAlign(TextAlign.Center)
                          } else{
                            Blank()
                              .height(6)
                          }
                          Rect()
                            .width(15)
                            .height(Math.max(value * 55 / 5500, 1))
                            .fill('#A88CFF')
                            .borderRadius(9)
                        }
                        .width(20)
                      })
                    }
                    .height(60)
                    .width('100%')
                    .margin({bottom:4})

                    Row() {
                      ForEach(this.xAxisDays, (day: string) => {
                        Text(`周${day}`)
                          .fontSize(9)
                          .fontColor('#A88CFF')
                          .fontWeight(FontWeight.Bold)
                          .textAlign(TextAlign.Center)
                          .margin({ left: 0, right: 0, bottom: 0 })
                          .width(20)
                      })
                    }
                    .width('100%')
                    .padding({ bottom: 0 })
                    .height(20)
                  }
                  .height("100%")
                }
                .alignContent(Alignment.BottomEnd)
                .height(100)
                Blank()
              }
              .width('100%')
              .height(200)
              .padding(15)
              .backgroundColor('#333333')
              .borderRadius(15)
              .scale({ x: this.stepCardScale, y: this.stepCardScale })
              .backgroundColor(this.stepCardRipple)
              .borderRadius(15)
              .onTouch((event: TouchEvent) => {
                if (event.type === TouchType.Down) {
                  this.stepCardScale = 0.97;
                  this.stepCardRipple = '#444444';
                  this.longPressTimer = setTimeout(() => { this.showStepActionSheet = true; }, this.longPressThreshold);
                } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                  this.resetCardVisual('step');
                  clearTimeout(this.longPressTimer);
                }
              })
              .onClick(() => {
                this.stepCardRipple = '#A88CFF';
                setTimeout(() => {
                  this.stepCardRipple = '#333333';
                  router.pushUrl({ url: 'pages/StepDetailPage' });
                }, 120);
              });
            }

            GridCol({
              span: 1
            }) {
              Column() {
                Row() {
                  Image($r('app.media.icon_running'))
                    .width(24)
                    .height(24);
                  Text('跑步')
                    .fontColor(Color.White)
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                    .margin({ left: 8 });
                  Blank();
                }
                .width('100%');

                Text('跑步距离')
                  .fontSize(16)
                  .fontColor(Color.White)
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 10 });
                Text(`${this.calculateTodayRunningDistance().toFixed(2)}公里`)
                  .fontSize(30)
                  .fontWeight(FontWeight.Bold)
                  .alignSelf(ItemAlign.Start)
                  .fontColor('#00BFFF');
                Divider()
                  .strokeWidth(1)
                  .color('#A9A9A9')
                  .margin({ top: 2, bottom: 2 });
                // 跑步周统计柱状图
                Stack() {
                  Column() {
                    Row() {
                      ForEach(this.getWeeklyRunningDistanceArray(), (value: number, idx: number) => {
                        Column() {
                          Blank().height(55 - value * 55 / 5);
                          // 条件渲染：当 value 不为 0 时显示文本标签
                          if (value !== 0) {
                            Text(`${value.toFixed(2)}`)
                              .fontSize(8)
                              .fontColor('#00BFFF')
                              .fontWeight(FontWeight.Bold)
                              .textAlign(TextAlign.Center)
                          } else {
                            Blank().height(6)
                          }
                          Rect()
                            .width(15)
                            .height(Math.max(value * 55 / 5, 1))
                            .fill('#00BFFF')
                            .borderRadius(9)
                        }
                        .width(20)
                      })
                    }
                    .height(60)
                    .width('100%')
                    .margin({ bottom: 4 })

                    Row() {
                      ForEach(this.xAxisDays, (day: string) => {
                        Text(`周${day}`)
                          .fontSize(9)
                          .fontColor('#00BFFF')
                          .fontWeight(FontWeight.Bold)
                          .textAlign(TextAlign.Center)
                          .margin({ left: 0, right: 0, bottom: 0 })
                          .width(20)
                      })
                    }
                    .width('100%')
                    .padding({ bottom: 0 })
                    .height(20)
                  }
                  .height('100%')
                }
                .alignContent(Alignment.BottomEnd)
                .height(100)
                Blank()
              }
              .width('100%')
              .height(200)
              .padding(15)
              .backgroundColor('#333333')
              .borderRadius(15)
              .scale({ x: this.runCardScale, y: this.runCardScale })
              .backgroundColor(this.runCardRipple)
              .borderRadius(15)
              .onTouch((event: TouchEvent) => {
                if (event.type === TouchType.Down) {
                  this.runCardScale = 0.97;
                  this.runCardRipple = '#444444';
                  this.longPressTimer = setTimeout(() => { this.showRunActionSheet = true; }, this.longPressThreshold);
                } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                  this.resetCardVisual('run');
                  clearTimeout(this.longPressTimer);
                }
              })
              .onClick(() => {
                this.runCardRipple = '#A88CFF';
                setTimeout(() => {
                  this.runCardRipple = '#333333';
                  router.pushUrl({ url: 'pages/RunningDetailPage' });
                }, 120);
              });
            }
          }
          .width('100%')
          .margin({ bottom: 20 });

          // 正念和单车卡片 (并排)
          GridRow({
            columns: 2,
            gutter: CommonConstants.CARD_MARGIN
          }) {
            GridCol({
              span: 1
            }) {
              Column() {
                Row() {
                  Image($r('app.media.icon_mindfulness'))
                    .width(24)
                    .height(24);
                  Text('正念')
                    .fontColor(Color.White)
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                    .margin({ left: 8 });
                  Blank();
                }
                .width('100%');

                Text('今天')
                  .fontSize(16)
                  .fontColor(Color.White)
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 10 });
                Text(`${this.calculateTodayMindfulnessDuration()}分钟`)
                  .fontSize(30)
                  .fontWeight(FontWeight.Bold)
                  .alignSelf(ItemAlign.Start)
                  .fontColor('#1CB0F6');

                Divider()
                  .strokeWidth(1)
                  .color('#A9A9A9')
                  .margin({ top: 2, bottom: 2 });

                // 正念周统计柱状图
                Stack() {
                  Column() {
                    Row() {
                      ForEach(this.getWeeklyMindfulnessDurationArray(), (value: number, idx: number) => {
                        Column() {
                          Blank().height(55 - value * 55 / 35);
                          // 条件渲染：当 value 不为 0 时显示文本标签
                          if (value !== 0) {
                            Text(`${value}`)
                              .fontSize(8)
                              .fontColor('#1CB0F6')
                              .fontWeight(FontWeight.Bold)
                              .textAlign(TextAlign.Center)
                          } else{
                            Blank()
                              .height(6)
                          }
                          Rect()
                            .width(15)
                            .height(Math.max(value * 55 / 35, 1))
                            .fill('#1CB0F6')
                            .borderRadius(9)
                        }
                        .width(20)
                      })
                    }
                    .height(60)
                    .width('100%')
                    .margin({bottom:4})

                    Row() {
                      ForEach(this.xAxisDays, (day: string) => {
                        Text(`周${day}`)
                          .fontSize(9)
                          .fontColor('#1CB0F6')
                          .fontWeight(FontWeight.Bold)
                          .textAlign(TextAlign.Center)
                          .margin({ left: 0, right: 0, bottom: 0 })
                          .width(20)
                      })
                    }
                    .width('100%')
                    .padding({ bottom: 0 })
                    .height(20)
                  }
                  .height("100%")
                }
                .alignContent(Alignment.BottomEnd)
                .height(100)
                Blank()
              }
              .width('100%')
              .height(200)
              .padding(15)
              .backgroundColor('#333333')
              .borderRadius(15)
              .scale({ x: this.mindCardScale, y: this.mindCardScale })
              .backgroundColor(this.mindCardRipple)
              .borderRadius(15)
              .onTouch((event: TouchEvent) => {
                if (event.type === TouchType.Down) {
                  this.mindCardScale = 0.97;
                  this.mindCardRipple = '#444444';
                  this.longPressTimer = setTimeout(() => { this.showMindActionSheet = true; }, this.longPressThreshold);
                } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                  this.resetCardVisual('mind');
                  clearTimeout(this.longPressTimer);
                }
              })
              .onClick(() => {
                this.mindCardRipple = '#A88CFF';
                setTimeout(() => {
                  this.mindCardRipple = '#333333';
                  router.pushUrl({ url: 'pages/MindfulnessDetailPage' });
                }, 120);
              });
            }

            GridCol({
              span: 1
            }) {
              Column() {
                Row() {
                  Image($r('app.media.icon_cycling'))
                    .width(24)
                    .height(24);
                  Text('单车')
                    .fontColor(Color.White)
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                    .margin({ left: 8 });
                  Blank();
                }
                .width('100%');

                Text('今天')
                  .fontSize(16)
                  .fontColor(Color.White)
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 10 });
                Text(`${this.calculateTodayCyclingDistance().toFixed(2)} 公里`)
                  .fontColor('#eb0f7ae7')
                  .fontSize(26)
                  .fontWeight(FontWeight.Bold)
                  .alignSelf(ItemAlign.Start);

                Divider()
                  .strokeWidth(1)
                  .color('#A9A9A9')
                  .margin({ top: 6, bottom: 2 });
                // 单车周统计柱状图
                Stack() {
                  Column() {
                    Row() {
                      ForEach(this.getWeeklyCyclingDistanceArray(), (value: number, idx: number) => {
                        Column() {
                          Blank().height(55 - value * 55 / 50);
                          if (value !== 0) {
                            Text(`${value.toFixed(1)}`)
                              .fontSize(8)
                              .fontColor('#eb0f7ae7')
                              .fontWeight(FontWeight.Bold)
                              .textAlign(TextAlign.Center)
                          } else {
                            Blank().height(6)
                          }
                          Rect()
                            .width(15)
                            .height(Math.max(value * 55 / 50, 1))
                            .fill('#eb0f7ae7')
                            .borderRadius(9)
                        }
                        .width(20)
                      })
                    }
                    .height(60)
                    .width('100%')
                    .margin({ bottom: 4 })
                    Row() {
                      ForEach(this.xAxisDays, (day: string) => {
                        Text(`周${day}`)
                          .fontSize(9)
                          .fontColor('#eb0f7ae7')
                          .fontWeight(FontWeight.Bold)
                          .textAlign(TextAlign.Center)
                          .margin({ left: 0, right: 0, bottom: 0 })
                          .width(20)
                      })
                    }
                    .width('100%')
                    .padding({ bottom: 0 })
                    .height(20)
                  }
                  .height('100%')
                }
                .alignContent(Alignment.BottomEnd)
                .height(100)
                Blank()
              }
              .width('100%')
              .height(200)
              .padding(15)
              .backgroundColor('#333333')
              .borderRadius(15)
              .scale({ x: this.cyclingCardScale, y: this.cyclingCardScale })
              .backgroundColor(this.cyclingCardRipple)
              .borderRadius(15)
              .onTouch((event: TouchEvent) => {
                if (event.type === TouchType.Down) {
                  this.cyclingCardScale = 0.97;
                  this.cyclingCardRipple = '#444444';
                  this.longPressTimer = setTimeout(() => { this.showCyclingActionSheet = true; }, this.longPressThreshold);
                } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                  this.resetCardVisual('cycling');
                  clearTimeout(this.longPressTimer);
                }
              })
              .onClick(() => {
                this.cyclingCardRipple = '#A88CFF';
                setTimeout(() => {
                  this.cyclingCardRipple = '#333333';
                  router.pushUrl({ url: 'pages/CyclingDetailPage' });
                }, 120);
              });
            }
          }
          .width('100%')
          .margin({ bottom: 20 });

          // 训练与练习 和 奖章 卡片 (并排)
          GridRow({
            columns: 2,
            gutter: CommonConstants.CARD_MARGIN
          }) {
            GridCol({
              span: 1
            }) {
              Column() {
                Row() {
                  Image($r('app.media.icon_training'))
                    .width(24)
                    .height(24);
                  Text('训练与练习')
                    .fontColor(Color.White)
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                    .margin({ left: 8 });
                  Blank();
                }
                .width('100%');

                Text(this.getTrainingPracticeStatus())
                  .fontSize(16)
                  .fontColor(Color.White)
                  .alignSelf(ItemAlign.Start)
                  .margin({ top: 10 });
                Blank()
              }
              .width('100%')
              .height(200)
              .padding(15)
              .backgroundColor('#333333')
              .borderRadius(15)
              .scale({ x: this.trainCardScale, y: this.trainCardScale })
              .backgroundColor(this.trainCardRipple)
              .borderRadius(15)
              .onTouch((event: TouchEvent) => {
                if (event.type === TouchType.Down) {
                  this.trainCardScale = 0.97;
                  this.trainCardRipple = '#444444';
                  this.longPressTimer = setTimeout(() => { this.showTrainActionSheet = true; }, this.longPressThreshold);
                } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                  this.resetCardVisual('train');
                  clearTimeout(this.longPressTimer);
                }
              })
              .onClick(() => {
                this.trainCardRipple = '#A88CFF';
                setTimeout(() => {
                  this.trainCardRipple = '#333333';
                  router.pushUrl({ url: 'pages/TrainingPracticePage', params: { from: 'summary' } });
                }, 120);
              });
            }

            GridCol({
              span: 1
            }) {
              Column() {
                Row() {
                  Image($r('app.media.icon'))
                    .width(24)
                    .height(24);
                  Text('奖章')
                    .fontColor(Color.White)
                    .fontSize(18)
                    .fontWeight(FontWeight.Medium)
                    .margin({ left: 8 });
                  Blank();
                }
                .width('100%');

                if (this.getLatestMedal() !== null) {
                  Column() {
                    Image($rawfile(this.getLatestMedal()!.image))
                      .width(70)
                      .height(70)
                      .objectFit(ImageFit.Contain)
                      .alignSelf(ItemAlign.Center)
                      .margin({ top: 12, bottom: 10 });
                    Text(this.getLatestMedal()!.name)
                      .fontSize(20)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(Color.White)
                      .alignSelf(ItemAlign.Center)
                      .margin({ bottom: 6 });
                    Text(this.getLatestMedal()!.desc)
                      .fontSize(13)
                      .fontColor(Color.White)
                      .textAlign(TextAlign.Start)
                      .alignSelf(ItemAlign.Start)
                      .margin({ bottom: 6});
                  }
                  .width('100%')
                  .padding({ top: -10, left: 10, right: 10 })
                  .backgroundColor('#333336')
                  .borderRadius(22)
                  .alignItems(HorizontalAlign.Center)
                  .justifyContent(FlexAlign.Center);
                } else {
                  Text('暂无奖章。')
                    .fontSize(16)
                    .fontColor(Color.Gray)
                    .margin({ top: 10 });
                }
                Blank()
              }
              .width('100%')
              .height(200)
              .padding(15)
              .backgroundColor('#333333')
              .borderRadius(15)
              .scale({ x: this.medalCardScale, y: this.medalCardScale })
              .backgroundColor(this.medalCardRipple)
              .borderRadius(15)
              .onTouch((event: TouchEvent) => {
                if (event.type === TouchType.Down) {
                  this.medalCardScale = 0.97;
                  this.medalCardRipple = '#444444';
                  this.longPressTimer = setTimeout(() => { this.showMedalActionSheet = true; }, this.longPressThreshold);
                } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                  this.resetCardVisual('medal');
                  clearTimeout(this.longPressTimer);
                }
              })
              .onClick(() => {
                this.medalCardRipple = '#A88CFF';
                setTimeout(() => {
                  this.medalCardRipple = '#333333';
                  AppStorage.setOrCreate('userId', 1);
                  router.pushUrl({ url: 'pages/MedalPage' });
                }, 120);
              });
            }
          }
          .width('100%')
          .margin({ bottom: 20 });

          // 趋势卡片
          Column() {
            Row() {
              Text('趋势')
                .fontSize(18)
                .fontWeight(FontWeight.Medium)
                .fontColor(Color.White)
                .margin({ right: 8 });
              Blank()
            }
            .width('100%')
            .margin({ bottom: 8 });
            Divider().color('#444444').strokeWidth(1)
            // 四宫格趋势项
            GridRow({ columns: 2, gutter: 0 }) {
              GridCol({ span: 1 }) {
                Row() {
                  // 活动icon
                  Stack() {
                    Circle().width(36).height(36).fill('#FF4081')
                    Text('活')
                      .fontSize(18)
                      .fontColor('#FFFFFF')
                      .fontWeight(FontWeight.Bold)
                      .alignSelf(ItemAlign.Center)
                  }
                  .margin({ right: 8 })
                  Column() {
                    Text('活动')
                      .fontSize(16)
                      .fontColor(Color.White)
                    Text('200千卡/天')
                      .fontSize(15)
                      .fontColor('#FF4081')
                  }
                }
                .margin({ top: 10, bottom: 10 })
              }
              GridCol({ span: 1 }) {
                Row() {
                  // 步行配速icon
                  Stack() {
                    Circle().width(36).height(36).fill('#A88CFF')
                    Text('步')
                      .fontSize(18)
                      .fontColor('#FFFFFF')
                      .fontWeight(FontWeight.Bold)
                      .alignSelf(ItemAlign.Center)
                  }
                  .margin({ right: 8 })
                  Column() {
                    Text('步行配速')
                      .fontSize(16)
                      .fontColor(Color.White)
                    Text('8.5min/公里')
                      .fontSize(15)
                      .fontColor('#A88CFF')
                  }
                }
                .margin({ top: 10, bottom: 10 })
              }
              GridCol({ span: 1 }) {
                Row() {
                  // 距离icon
                  Stack() {
                    Circle().width(36).height(36).fill('#00BFFF')
                    Text('距')
                      .fontSize(18)
                      .fontColor('#FFFFFF')
                      .fontWeight(FontWeight.Bold)
                      .alignSelf(ItemAlign.Center)
                  }
                  .margin({ right: 8 })
                  Column() {
                    Text('距离')
                      .fontSize(16)
                      .fontColor(Color.White)
                    Text('6.0公里/天')
                      .fontSize(15)
                      .fontColor('#00BFFF')
                  }
                }
                .margin({ top: 10, bottom: 10 })
              }
              GridCol({ span: 1 }) {
                Row() {
                  // 跑步配速icon
                  Stack() {
                    Circle().width(36).height(36).fill('#A88CFF')
                    Text('跑')
                      .fontSize(18)
                      .fontColor('#FFFFFF')
                      .fontWeight(FontWeight.Bold)
                      .alignSelf(ItemAlign.Center)
                  }
                  .margin({ right: 8 })
                  Column() {
                    Text('跑步配速')
                      .fontSize(16)
                      .fontColor(Color.White)
                    Text('4.5min/公里')
                      .fontSize(15)
                      .fontColor('#A88CFF')
                  }
                }
                .margin({ top: 10, bottom: 10 })
              }
            }
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#333333')
          .borderRadius(15)
          .margin({ bottom: 20 });

          // 编辑摘要按钮
          Button('编辑摘要')
            .width('100%')
            .height(50)
            .fontSize(18)
            .fontColor(Color.White)
            .backgroundColor('#ffdd5634') // 更改为深灰色
            .borderRadius(15)
            .margin({ bottom: 20 })
            .onClick(() => {
              // 点击编辑摘要按钮的逻辑
              // router.pushUrl({ url: 'pages/EditSummaryPage' }); // 示例：可以跳转到编辑页面
              console.log('点击了编辑摘要按钮');
            });
        }
        .width('100%')
        .padding({ left: 16, right: 16 })
        .alignItems(HorizontalAlign.Start);

        if (this.showRingActionSheet) {
          Column() {
            Blank().backgroundColor('rgba(0,0,0,0.3)').height('100%').width('100%')
              .onClick(() => { this.showRingActionSheet = false; });
            Column() {
              Text('健身圆环操作').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Color.White).margin({ top: 16, bottom: 8 });
              Button('查看详情').width('90%').margin({ bottom: 8 })
                .onClick(() => { router.pushUrl({ url: 'pages/ActivityDetailPage' }); this.showRingActionSheet = false; });
              Button('分享').width('90%').margin({ bottom: 8 })
                .onClick(() => { prompt.showToast({ message: '分享功能开发中' }); this.showRingActionSheet = false; });
              Button('取消').width('90%')
                .onClick(() => { this.showRingActionSheet = false; });
            }
            .backgroundColor('#222225')
            .borderRadius(20)
            .width('100%')
            .padding(20)
            .margin({ top: '70%' });
          }
          .position({ x: 0, y: 0 })
          .zIndex(99);
        }

        if (this.showStepActionSheet) {
          Column() {
            Blank().backgroundColor('rgba(0,0,0,0.3)').height('100%').width('100%')
              .onClick(() => { this.showStepActionSheet = false; });
            Column() {
              Text('步数操作').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Color.White).margin({ top: 16, bottom: 8 });
              Button('查看详情').width('90%').margin({ bottom: 8 })
                .onClick(() => { router.pushUrl({ url: 'pages/StepDetailPage' }); this.showStepActionSheet = false; });
              Button('取消').width('90%')
                .onClick(() => { this.showStepActionSheet = false; });
            }
            .backgroundColor('#222225')
            .borderRadius(20)
            .width('100%')
            .padding(20)
            .margin({ top: '70%' });
          }
          .position({ x: 0, y: 0 })
          .zIndex(99);
        }

        if (this.showRunActionSheet) {
          Column() {
            Blank().backgroundColor('rgba(0,0,0,0.3)').height('100%').width('100%')
              .onClick(() => { this.showRunActionSheet = false; });
            Column() {
              Text('跑步操作').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Color.White).margin({ top: 16, bottom: 8 });
              Button('查看详情').width('90%').margin({ bottom: 8 })
                .onClick(() => { router.pushUrl({ url: 'pages/RunningDetailPage' }); this.showRunActionSheet = false; });
              Button('取消').width('90%')
                .onClick(() => { this.showRunActionSheet = false; });
            }
            .backgroundColor('#222225')
            .borderRadius(20)
            .width('100%')
            .padding(20)
            .margin({ top: '70%' });
          }
          .position({ x: 0, y: 0 })
          .zIndex(99);
        }

        if (this.showMindActionSheet) {
          Column() {
            Blank().backgroundColor('rgba(0,0,0,0.3)').height('100%').width('100%')
              .onClick(() => { this.showMindActionSheet = false; });
            Column() {
              Text('正念操作').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Color.White).margin({ top: 16, bottom: 8 });
              Button('查看详情').width('90%').margin({ bottom: 8 })
                .onClick(() => { router.pushUrl({ url: 'pages/MindfulnessDetailPage' }); this.showMindActionSheet = false; });
              Button('取消').width('90%')
                .onClick(() => { this.showMindActionSheet = false; });
            }
            .backgroundColor('#222225')
            .borderRadius(20)
            .width('100%')
            .padding(20)
            .margin({ top: '70%' });
          }
          .position({ x: 0, y: 0 })
          .zIndex(99);
        }

        if (this.showCyclingActionSheet) {
          Column() {
            Blank().backgroundColor('rgba(0,0,0,0.3)').height('100%').width('100%')
              .onClick(() => { this.showCyclingActionSheet = false; });
            Column() {
              Text('单车操作').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Color.White).margin({ top: 16, bottom: 8 });
              Button('查看详情').width('90%').margin({ bottom: 8 })
                .onClick(() => { router.pushUrl({ url: 'pages/CyclingDetailPage' }); this.showCyclingActionSheet = false; });
              Button('取消').width('90%')
                .onClick(() => { this.showCyclingActionSheet = false; });
            }
            .backgroundColor('#222225')
            .borderRadius(20)
            .width('100%')
            .padding(20)
            .margin({ top: '70%' });
          }
          .position({ x: 0, y: 0 })
          .zIndex(99);
        }

        if (this.showTrainActionSheet) {
          Column() {
            Blank().backgroundColor('rgba(0,0,0,0.3)').height('100%').width('100%')
              .onClick(() => { this.showTrainActionSheet = false; });
            Column() {
              Text('训练操作').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Color.White).margin({ top: 16, bottom: 8 });
              Button('查看详情').width('90%').margin({ bottom: 8 })
                .onClick(() => { router.pushUrl({ url: 'pages/TrainingPracticePage', params: { from: 'summary' } }); this.showTrainActionSheet = false; });
              Button('取消').width('90%')
                .onClick(() => { this.showTrainActionSheet = false; });
            }
            .backgroundColor('#222225')
            .borderRadius(20)
            .width('100%')
            .padding(20)
            .margin({ top: '70%' });
          }
          .position({ x: 0, y: 0 })
          .zIndex(99);
        }

        if (this.showMedalActionSheet) {
          Column() {
            Blank().backgroundColor('rgba(0,0,0,0.3)').height('100%').width('100%')
              .onClick(() => { this.showMedalActionSheet = false; });
            Column() {
              Text('奖章操作').fontSize(18).fontWeight(FontWeight.Bold).fontColor(Color.White).margin({ top: 16, bottom: 8 });
              Button('查看详情').width('90%').margin({ bottom: 8 })
                .onClick(() => { AppStorage.setOrCreate('userId', 1); router.pushUrl({ url: 'pages/MedalPage' }); this.showMedalActionSheet = false; });
              Button('取消').width('90%')
                .onClick(() => { this.showMedalActionSheet = false; });
            }
            .backgroundColor('#222225')
            .borderRadius(20)
            .width('100%')
            .padding(20)
            .margin({ top: '70%' });
          }
          .position({ x: 0, y: 0 })
          .zIndex(99);
        }
      }
      .width('100%')
    }
    .scrollBar(BarState.Auto)
    .backgroundColor(Color.Black)
    .width('100%')
  }
}

@Entry
@Component
struct SummaryPageEntry {
  build() {
    Column() {
      SummaryPage()
    }
    .width('100%')
    .height('100%')
  }
}