import { rdbStore } from '../entryability/EntryAbility';
import relationalStore from '@ohos.data.relationalStore';
import { SummaryPage } from './SummaryPage';
import { CategoryPage } from './CategoryPage';
import { initDataBase } from './InitDataBase';

// 定义表格数据的接口
export interface UserProfile {
  user_id: number;
  username: string;
  daily_calorie_goal: number;
  created_at: string;
}

export interface Activity {
  activity_id: number;
  user_id: number;
  activity_type: string;
  start_time: string;
  end_time: string;
  duration_minutes: number;
  distance_km: number;
  calories_burned: number;
  steps_count: number;
  elevation_gain_meters: number;
  description: string;
  walking_pace: number;
  running_pace: number;
  cycling_pace: number;
}

export interface Award {
  award_id: number;
  award_name: string;
  award_description: string;
  target_value: number;
  target_unit: string;
  image_path: string;
}

export interface UserAward {
  user_award_id: number;
  user_id: number;
  award_id: number;
  current_progress: number;
  is_earned: number;
  earned_date: string;
}

@Entry
@Component
struct Index {
  @State userProfiles: UserProfile[] = [];
  @State activities: Activity[] = [];
  @State awards: Award[] = [];
  @State userAwards: UserAward[] = [];
  @State selectedTabIndex: number = 0;

  private async loadUserProfiles() {
    try {
      if (!rdbStore) {
        console.error('数据库未初始化');
        return;
      }
      const sql = 'SELECT * FROM user_profile';
      const resultSet = await rdbStore.querySql(sql);
      const profiles: UserProfile[] = [];

      while (resultSet.goToNextRow()) {
        const profile: UserProfile = {
          user_id: resultSet.getLong(resultSet.getColumnIndex('user_id')),
          username: resultSet.getString(resultSet.getColumnIndex('username')),
          daily_calorie_goal: resultSet.getLong(resultSet.getColumnIndex('daily_calorie_goal')),
          created_at: resultSet.getString(resultSet.getColumnIndex('created_at'))
        };
        profiles.push(profile);
      }
      this.userProfiles = profiles;
    } catch (err) {
      console.error('Failed to load user profiles:', err);
    }
  }

  private async loadActivities() {
    try {
      if (!rdbStore) {
        console.error('数据库未初始化');
        return;
      }
      const sql = 'SELECT * FROM activities';
      const resultSet = await rdbStore.querySql(sql);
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
      this.activities = activities;
    } catch (err) {
      console.error('Failed to load activities:', err);
    }
  }

  private async loadAwards() {
    try {
      if (!rdbStore) {
        console.error('数据库未初始化');
        return;
      }
      const sql = 'SELECT * FROM awards';
      const resultSet = await rdbStore.querySql(sql);
      const awards: Award[] = [];

      while (resultSet.goToNextRow()) {
        const award: Award = {
          award_id: resultSet.getLong(resultSet.getColumnIndex('award_id')),
          award_name: resultSet.getString(resultSet.getColumnIndex('award_name')),
          award_description: resultSet.getString(resultSet.getColumnIndex('award_description')),
          target_value: resultSet.getLong(resultSet.getColumnIndex('target_value')),
          target_unit: resultSet.getString(resultSet.getColumnIndex('target_unit')),
          image_path: resultSet.getString(resultSet.getColumnIndex('image_path'))
        };
        awards.push(award);
      }
      this.awards = awards;
    } catch (err) {
      console.error('Failed to load awards:', err);
    }
  }

  private async loadUserAwards() {
    try {
      if (!rdbStore) {
        console.error('数据库未初始化');
        return;
      }
      const sql = 'SELECT * FROM user_awards';
      const resultSet = await rdbStore.querySql(sql);
      const userAwards: UserAward[] = [];

      while (resultSet.goToNextRow()) {
        const userAward: UserAward = {
          user_award_id: resultSet.getLong(resultSet.getColumnIndex('user_award_id')),
          user_id: resultSet.getLong(resultSet.getColumnIndex('user_id')),
          award_id: resultSet.getLong(resultSet.getColumnIndex('award_id')),
          current_progress: resultSet.getLong(resultSet.getColumnIndex('current_progress')),
          is_earned: resultSet.getLong(resultSet.getColumnIndex('is_earned')),
          earned_date: resultSet.getString(resultSet.getColumnIndex('earned_date'))
        };
        userAwards.push(userAward);
      }
      this.userAwards = userAwards;
    } catch (err) {
      console.error('Failed to load user awards:', err);
    }
  }

  async onPageShow() {
    try {
      // 确保今日活动数据存在（关键步骤，失败则终止后续操作）
      await initDataBase.ensureTodayActivityData();
      console.info('今日数据检查完成');
      // 并行加载无依赖关系的数据
      await Promise.all([
        this.loadUserProfiles(),
        this.loadActivities(),
        this.loadAwards(),
        this.loadUserAwards()
      ]);
      console.info('所有数据加载完成');
      // console.info('所有活动数据:', JSON.stringify(this.activities, null, 2));
    } catch (error) {
      console.error('初始化失败:', error);
      // 可添加全局错误提示或降级处
    }
  }


  build() {
    Column() {
      Tabs({
        barPosition: BarPosition.End
      }) {
        TabContent() {
          // 只有数据加载完毕才渲染SummaryPage
          if (this.userProfiles.length > 0 && this.activities.length > 0 && this.awards.length > 0 && this.userAwards.length > 0) {
            SummaryPage({
              userProfiles: this.userProfiles,
              activities: this.activities,
              awards: this.awards,
              userAwards: this.userAwards
            })
          } else {
            Text('数据加载中...').fontColor(Color.Gray).fontSize(18).width('100%').height(200).textAlign(TextAlign.Center)
          }
        }
        .tabBar(this.buildTabBarItem('摘要', $r('app.media.icon_summary'),$r('app.media.icon_summary1') ,0))

        TabContent() {
          CategoryPage({
            userProfiles: this.userProfiles,
            activities: this.activities,
            awards: this.awards,
            userAwards: this.userAwards
          })
        }
        .tabBar(this.buildTabBarItem('类别', $r('app.media.icon_category'),$r('app.media.icon_category1') ,1))
      }
      .backgroundColor(Color.Black)
      .onChange((index: number) => {
        this.selectedTabIndex = index;
      })
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }
  @Builder
  private buildTabBarItem(name: string, icon1: Resource,icon2:Resource, index: number) {
    Column() {
      Image(this.selectedTabIndex===index ? icon2 : icon1).size({width:25,height:25})
      Text(name)
        .fontSize(12)
        .fontColor(this.selectedTabIndex === index ? Color.Green : Color.Gray)
    }
  }

}