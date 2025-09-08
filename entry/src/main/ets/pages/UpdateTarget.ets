// entry/src/main/ets/pages/UpdateTarget.ets 的完整正确内容
import router from '@ohos.router';
import { rdbStore } from '../entryability/EntryAbility';
import relationalStore from '@ohos.data.relationalStore';
import { UserProfile } from './Index'; // 导入UserProfile接口

interface UpdateTargetParams  {
  userId?: number // 匹配ActivityDetailPage传递的参数名
};

@Entry
@Component
struct UpdateTarget {
  @State dailyGoal: number = 0; // 每日目标，从UserProfile初始化
  private userProfile: UserProfile | null = null; // 用于接收传递过来的userProfile，并从数据库加载完整信息

  async aboutToAppear(): Promise<void> {
    // 从路由参数中获取user_id
    const params = router.getParams() as UpdateTargetParams;
    const userId = params.userId; // 正确从params.userId获取user_id
    console.info('UpdateTarget: aboutToAppear 接收到的 userId:', userId);

    if (userId !== undefined && rdbStore) {
      try {
        let predicates = new relationalStore.RdbPredicates('user_profile');
        predicates.equalTo('user_id', userId);
        const resultSet = await rdbStore.query(predicates);

        if (resultSet.goToFirstRow()) {
          this.userProfile = {
            user_id: resultSet.getLong(resultSet.getColumnIndex('user_id')),
            username: resultSet.getString(resultSet.getColumnIndex('username')),
            daily_calorie_goal: resultSet.getLong(resultSet.getColumnIndex('daily_calorie_goal')),
            created_at: resultSet.getString(resultSet.getColumnIndex('created_at'))
          };
          this.dailyGoal = this.userProfile.daily_calorie_goal; // 初始化目标值为用户当前目标
          console.info('UpdateTarget: 从数据库加载了最新的用户配置：', JSON.stringify(this.userProfile));
        } else {
          console.warn('UpdateTarget: 未在数据库中找到用户配置，使用默认目标值 2000。');
          this.dailyGoal = 2000; // 如果找不到用户，设置默认目标
        }
        resultSet.close();
      } catch (e) {
        console.error('UpdateTarget: 加载用户配置失败', JSON.stringify(e));
        this.dailyGoal = 2000; // 加载失败，设置默认目标
      }
    } else {
      console.warn('UpdateTarget: 未接收到user_id或rdbStore未准备好。使用默认目标值 2000。');
      this.dailyGoal = 2000; // 没有user_id或rdbStore未准备好，设置默认目标
    }
  }

  private async updateGoalInDatabase(): Promise<void> {
    if (!this.userProfile || !rdbStore) {
      console.error('更新目标失败：userProfile或rdbStore未准备好');
      return;
    }
    if (this.dailyGoal <= 0) {
      console.error('更新目标失败：无效的目标值', this.dailyGoal);
      return;
    }

    const valuesBucket: relationalStore.ValuesBucket = { daily_calorie_goal: this.dailyGoal };
    let predicates = new relationalStore.RdbPredicates('user_profile');
    predicates.equalTo('user_id', this.userProfile.user_id);

    try {
      await rdbStore.update(valuesBucket, predicates);
      console.info('数据库目标更新成功！新目标值：', this.dailyGoal);
      router.back(); // 更新成功后返回上一页
    } catch (e) {
      console.error('数据库更新失败:', JSON.stringify(e));
    }
  }

  build() {
    Column() {
      // 顶部操作栏
      Row() {
        Text('取消')
          .fontColor('#ffacf305')
          .fontSize(18)
          .onClick(() => {
            router.back();
          });

        Blank();

        Text('定时')
          .fontColor('#ffacf305')
          .fontSize(18);
      }
      .width('100%')
      .height(50)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center);

      // 每日活动目标标题
      Text('每日活动目标')
        .fontSize(28)
        .fontColor(Color.White)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 30, bottom: 10 });

      // 描述
      Text('根据活跃度或期望活跃度设置每日目标。')
      .fontSize(16)
        .fontColor(Color.Gray)
        .textAlign(TextAlign.Center)
        .margin({ bottom: 50 });

      // 目标值增减控件
      Row() {
        Button() {
          Text('-')
            .fontColor(Color.White)
            .fontSize(24)
            .fontWeight(FontWeight.Bold);
        }
        .type(ButtonType.Circle)
        .width(45)
        .height(45)
        .backgroundColor(Color.Red)
        .onClick(() => {
          if (this.dailyGoal > 100) { // 假设最小目标为100
            this.dailyGoal -= 100;
          }
        });

        Text(`${this.dailyGoal}`)
          .fontSize(50)
          .fontColor(Color.White)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 20, right: 20 });

        Button() {
          Text('+')
            .fontColor(Color.White)
            .fontSize(24)
            .fontWeight(FontWeight.Bold);
        }
        .type(ButtonType.Circle)
        .width(45)
        .height(45)
        .backgroundColor(Color.Red)
        .onClick(() => {
          this.dailyGoal += 100; // 每次增加100
        });
      }
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 10 });

      Text('千焦/天')
        .fontSize(16)
        .fontColor(Color.Gray)
        .margin({ bottom: 80 });

      Blank(); // 占据剩余空间，将底部按钮推到底部

      // 更改活动目标按钮
      Button('更改活动目标')
        .fontWeight(FontWeight.Bold)
        .width('90%')
        .height(50)
        .fontSize(23)
        .fontColor('#ffacf305') // 使用截图中的颜色
        .backgroundColor('#ff313435') // 使用截图中的颜色
        .borderRadius(15)
        .margin({ bottom: 20 })
        .onClick(() => {
          this.updateGoalInDatabase();
        });
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black); // 黑色背景
  }
}