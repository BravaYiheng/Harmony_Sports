import router from '@ohos.router';
import { rdbStore } from '../entryability/EntryAbility';
import relationalStore from '@ohos.data.relationalStore';
import { Award, UserAward } from './Index';

interface MedalInfo {
  awardId: number;
  name: string;
  desc: string;
  target: number;
  unit: string;
  image: string;
  progress: number;
  isEarned: boolean;
  earnedDate?: string;
}

interface UserAwardMapValue {
  progress: number;
  isEarned: boolean;
  earnedDate?: string;
}

// 数据库检查用类型声明
interface AwardRow {
  award_id: number;
  award_name: string;
  image_path: string;
}

interface UserAwardRow {
  user_award_id: number;
  award_id: number;
  current_progress: number;
  is_earned: number;
  earned_date: string;
}

@Entry
@Component
struct MedalPage {
  @State userId: number = 0;
  @State allMedals: MedalInfo[] = [];
  @State nextMedal: MedalInfo | null = null;
  @State latestMedal: MedalInfo | null = null;
  @State earnedMedals: MedalInfo[] = [];
  @State remainEarnedCount: number = 0;
  @State earnedMedalRows: MedalInfo[][] = [];
  @State from: string = 'summary'; // 新增，默认来源

  aboutToAppear() {
    const params = router.getParams() as Record<string, string>;
    if (params && typeof params.from === 'string') {
      this.from = params.from;
    }
    const uid = AppStorage.get<number>('userId');
    if (typeof uid === 'number') {
      this.userId = uid;
    }
    this.loadMedalData();
    this.checkDatabaseData();
    this.insertTestUserAwards();
  }

  private async loadMedalData() {
    if (!rdbStore || !this.userId) return;
    // 1. 查询所有奖章
    let awards: MedalInfo[] = [];
    let predicates = new relationalStore.RdbPredicates('awards');
    const resultSet = await rdbStore.query(predicates);
    while (resultSet.goToNextRow()) {
      awards.push({
        awardId: resultSet.getLong(resultSet.getColumnIndex('award_id')),
        name: resultSet.getString(resultSet.getColumnIndex('award_name')),
        desc: resultSet.getString(resultSet.getColumnIndex('award_description')),
        target: resultSet.getLong(resultSet.getColumnIndex('target_value')),
        unit: resultSet.getString(resultSet.getColumnIndex('target_unit')),
        image: resultSet.getString(resultSet.getColumnIndex('image_path')),
        progress: 0,
        isEarned: false,
        earnedDate: ''
      } as MedalInfo);
    }
    resultSet.close();

    // 2. 查询用户奖章进度
    let predicates2 = new relationalStore.RdbPredicates('user_awards');
    predicates2.equalTo('user_id', this.userId);
    const resultSet2 = await rdbStore.query(predicates2);
    let userAwardMap: Record<number, UserAwardMapValue> = {};
    while (resultSet2.goToNextRow()) {
      const awardId = resultSet2.getLong(resultSet2.getColumnIndex('award_id'));
      userAwardMap[awardId] = {
        progress: resultSet2.getLong(resultSet2.getColumnIndex('current_progress')),
        isEarned: resultSet2.getLong(resultSet2.getColumnIndex('is_earned')) === 1,
        earnedDate: resultSet2.getString(resultSet2.getColumnIndex('earned_date'))
      } as UserAwardMapValue;
    }
    resultSet2.close();

    // 3. 合并进度
    for (let medal of awards) {
      if (userAwardMap[medal.awardId]) {
        medal.progress = userAwardMap[medal.awardId].progress;
        medal.isEarned = userAwardMap[medal.awardId].isEarned;
        medal.earnedDate = userAwardMap[medal.awardId].earnedDate;
      }
    }
    this.allMedals = [...awards];

    // 4. 已获得奖章
    const earned = awards.filter(m => m.isEarned).sort((a, b) => (b.earnedDate || '').localeCompare(a.earnedDate || ''));
    this.earnedMedals = [...earned];
    this.remainEarnedCount = Math.max(0, earned.length - 3);
    this.latestMedal = earned.length > 0 ? earned[0] : null;

    // 5. 下一个即将获得的奖章
    const notEarned = awards.filter(m => !m.isEarned);
    this.nextMedal = notEarned.length > 0 ? notEarned.sort((a, b) => b.progress / b.target - a.progress / a.target)[0] : null;

    // 分组已获得奖章（每行两个）
    let rows: MedalInfo[][] = [];
    for (let i = 0; i < this.earnedMedals.length; i += 2) {
      rows.push([this.earnedMedals[i], this.earnedMedals[i + 1]].filter(Boolean));
    }
    this.earnedMedalRows = rows;

    // 日志输出
    console.info('allMedals:', JSON.stringify(this.allMedals));
    console.info('nextMedal:', JSON.stringify(this.nextMedal));
    console.info('latestMedal:', JSON.stringify(this.latestMedal));
    console.info('earnedMedals:', JSON.stringify(this.earnedMedals));
    console.info('MedalPage allMedals:', JSON.stringify(this.allMedals));
    console.info('MedalPage nextMedal:', JSON.stringify(this.nextMedal));
    console.info('MedalPage latestMedal:', JSON.stringify(this.latestMedal));
    console.info('MedalPage earnedMedals:', JSON.stringify(this.earnedMedals));
  }

  // 检查数据库awards和user_awards表内容
  private async checkDatabaseData() {
    if (!rdbStore) {
      console.error('checkDatabaseData: rdbStore未初始化');
      return;
    }
    // 查询awards表
    try {
      const awardsResult = await rdbStore.querySql('SELECT * FROM awards');
      let awardsRows: AwardRow[] = [];
      while (awardsResult.goToNextRow()) {
        awardsRows.push({
          award_id: awardsResult.getLong(awardsResult.getColumnIndex('award_id')),
          award_name: awardsResult.getString(awardsResult.getColumnIndex('award_name')),
          image_path: awardsResult.getString(awardsResult.getColumnIndex('image_path'))
        });
      }
      console.info('awards表内容:', JSON.stringify(awardsRows));
      awardsResult.close();
    } catch (e) {
      console.error('查询awards表失败:', JSON.stringify(e));
    }
    // 查询user_awards表
    try {
      const userAwardsResult = await rdbStore.querySql(`SELECT * FROM user_awards WHERE user_id=${this.userId}`);
      let userAwardsRows: UserAwardRow[] = [];
      while (userAwardsResult.goToNextRow()) {
        userAwardsRows.push({
          user_award_id: userAwardsResult.getLong(userAwardsResult.getColumnIndex('user_award_id')),
          award_id: userAwardsResult.getLong(userAwardsResult.getColumnIndex('award_id')),
          current_progress: userAwardsResult.getLong(userAwardsResult.getColumnIndex('current_progress')),
          is_earned: userAwardsResult.getLong(userAwardsResult.getColumnIndex('is_earned')),
          earned_date: userAwardsResult.getString(userAwardsResult.getColumnIndex('earned_date'))
        });
      }
      console.info('user_awards表内容:', JSON.stringify(userAwardsRows));
      userAwardsResult.close();
    } catch (e) {
      console.error('查询user_awards表失败:', JSON.stringify(e));
    }
  }

  // 插入测试用户奖章数据
  private async insertTestUserAwards() {
    console.info('insertTestUserAwards userId:', this.userId);
    if (!rdbStore || !this.userId) return;
    // 检查是否已存在，避免重复插入
    const checkResult = await rdbStore.querySql(`SELECT COUNT(*) as cnt FROM user_awards WHERE user_id=${this.userId}`);
    let already = false;
    if (checkResult.goToFirstRow() && checkResult.getLong(0) > 0) {
      already = true;
    }
    checkResult.close();
    if (already) {
      console.info('user_awards已存在测试数据，跳过插入');
      return;
    }
    // 插入三条测试数据
    const sqls = [
      `INSERT INTO user_awards (user_id, award_id, current_progress, is_earned, earned_date) VALUES (${this.userId}, 1, 5, 0, NULL);`,
      `INSERT INTO user_awards (user_id, award_id, current_progress, is_earned, earned_date) VALUES (${this.userId}, 2, 10000, 1, '2025-06-18T21:00:00Z');`,
      `INSERT INTO user_awards (user_id, award_id, current_progress, is_earned, earned_date) VALUES (${this.userId}, 3, 50, 1, '2025-06-17T20:00:00Z');`
    ];
    for (let sql of sqls) {
      try {
        await rdbStore.executeSql(sql);
        console.info('插入user_awards测试数据:', sql);
      } catch (e) {
        console.error('插入user_awards失败:', e && e.message ? e.message : JSON.stringify(e));
      }
    }
    // 插入后刷新数据
    this.loadMedalData();
    this.checkDatabaseData();
  }

  build() {
    Column() {
      // 顶部返回栏（两行）
      // 第一行：返回区域
      Row() {
        Image($r('app.media.icon_back'))
          .width(24)
          .height(24)
          .margin({ right: 4 });
        Text(this.from === 'category' ? '所有类别' : '摘要')
          .fontColor('#AFFF2F')
          .fontSize(16)
          .fontWeight(FontWeight.Medium);
      }
      .onClick(() => router.back())
      .margin({ top: 32, left: 16 });
      // 第二行："奖章"大标题
      Text('奖章')
        .fontColor(Color.White)
        .fontSize(32)
        .fontWeight(FontWeight.Bold)
        .alignSelf(ItemAlign.Start)
        .margin({ top: 16, bottom: 4 ,left:35});

      // 兜底提示，便于排查数据问题
      if (!this.nextMedal && !this.latestMedal && (!this.earnedMedals || this.earnedMedals.length === 0)) {
        Text('暂无奖章数据，请检查数据库和用户ID').fontColor(Color.Gray).fontSize(18).margin({ top: 40 });
      }

      // 下一个即将获得的奖章
      if (this.nextMedal) {
        Row() {
          // 奖章图标
          Image($rawfile(this.nextMedal.image))
            .width(85)
            .height(85)
            .margin({ left: 10, right: 18 })
            .alignSelf(ItemAlign.Center)
          // 右侧内容
          Column({ space: 4 }) {

            Text('即将获得')
              .fontSize(14)
              .fontColor('#AFFF2F')
              .margin({ bottom: 2 })
              .alignSelf(ItemAlign.Start)
            // 居中"最坚持奖"
            Row() {
              Text(this.nextMedal.name)
                .fontSize(28)
                .fontWeight(FontWeight.Bold)
                .fontColor(Color.White)
            }
            .width('100%')
            .margin({bottom:10})
            .padding({left:60})
            Column(){
              Text(`当前进度：${this.nextMedal.progress}/${this.nextMedal.target} ${this.nextMedal.unit}`)
                .fontSize(16)
                .fontColor('#AFFF2F')
                .margin({ top: 2 ,left:15,bottom:5})
                .alignSelf(ItemAlign.Start)
              Text('要求：'+this.nextMedal.desc)
                .fontSize(16)
                .fontColor(Color.White)
                .alignSelf(ItemAlign.Start)
                .margin({left:-10})
            }
            .width('100%')
            .padding({left:45})
          }
          .width('100%')
        }
        .height(130)
        .backgroundColor('#222225')
        .borderRadius(20)
        .margin({ top: 12, left: 15, right: 6 })
        .width('91%')
      }

      // 已获得奖章（全部，一行两个，大小和所有奖章界面一致）
      if (this.earnedMedalRows.length > 0) {
        ForEach(this.earnedMedalRows, (row: MedalInfo[], rowIdx: number) => {
          Row() {
            ForEach(row, (medal: MedalInfo, colIdx: number) => {
              Column() {
                Text('已获得奖章')
                  .fontSize(18)
                  .fontColor('#AFFF2F')
                  .fontWeight(FontWeight.Bold)
                  .margin({ top: 12, bottom: 8 });
                Image($rawfile(medal.image))
                  .width(100)
                  .height(100)
                  .margin({ top: 0, bottom: 8 })
                  .alignSelf(ItemAlign.Center);
                Text(medal.name)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
                  .margin({ top: 2 })
                  .alignSelf(ItemAlign.Center);
                Text(medal.desc)
                  .fontSize(16)
                  .fontColor(Color.White)
                  .margin({ top: 2, bottom: 2 })
                  .alignSelf(ItemAlign.Center);
                Text(medal.earnedDate ? `获得时间：${medal.earnedDate.split('T')[0]}` : '')
                  .fontSize(14)
                  .fontColor(Color.Gray)
                  .margin({ top: 2, bottom: 8 })
                  .alignSelf(ItemAlign.Center);
              }
              .backgroundColor('#222225')
              .borderRadius(20)
              .margin({ left: 10, right: 6, top: 8 })
              .width('45%')
              .height(220);
            });
            if (row.length < 2) {
              Blank()
                .width('45%')
                .margin({ left: 10, right: 6, top: 8 });
            }
          }
          .width('100%')
          .padding({ left: 6, right: 6 });
        });
      }

      // 只保留"查看全部奖章"按钮
      Row() {
        Text('查看全部奖章')
          .fontColor('#AFFF2F')
          .fontSize(16)
          .margin({ left: 24, top: 8, bottom: 8 })
          .onClick(() => {
            router.pushUrl({ url: 'pages/AllMedalsPage', params: { userId: this.userId } });
          });
      }
      .margin({ left: 16, top: 8, bottom: 8 });
      Blank();
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black);
  }
} 