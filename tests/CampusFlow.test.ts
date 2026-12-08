import { campusOf, spotsOf, nextCampusName, meetupSpotLabel, isSpotListed } from '../entry/src/main/ets/service/CampusFlow';
import { CAMPUSES, DEFAULT_CAMPUS } from '../entry/src/main/ets/data/Campus';

let n = 0;
function ok(cond: boolean, msg: string): void {
  n++;
  if (!cond) {
    throw new Error('ASSERT FAIL: ' + msg);
  }
}

// 校区集合：默认校区必须排在第一位，切换时才不会跳到未知校区
ok(DEFAULT_CAMPUS === '北京大学', '默认校区为北京大学（参考图第 9 屏）');
ok(CAMPUSES.length === 2, '两个校区');
ok(CAMPUSES[0].name === DEFAULT_CAMPUS, '默认校区排第一');
ok(CAMPUSES[1].name === '清华大学', '第二校区为清华大学');

// 按校名取校区：未知校名返回 null，不抛异常
const pku = campusOf('北京大学');
ok(pku !== null, '北京大学可取到');
ok(pku!.name === '北京大学', '返回的校区名与入参一致');
ok(campusOf('未知大学') === null, '未知校名返回 null');

// 交易地点推荐：三条文案取自参考图，蓝绿图标交替
const spots = spotsOf('北京大学');
ok(spots.length === 3, '北京大学三条推荐地点');
ok(spots[0].name === '图书馆门口' && spots[0].reason === '人流量大', '第一条：图书馆门口（人流量大）');
ok(spots[1].name === '学生生活中心' && spots[1].reason === '交通便利', '第二条：学生生活中心（交通便利）');
ok(spots[2].name === '宿舍区快递点' && spots[2].reason === '方便快递', '第三条：宿舍区快递点（方便快递）');
ok(spots[0].tone === 'blue' && spots[1].tone === 'green' && spots[2].tone === 'blue', '图标蓝绿交替');
ok(spotsOf('未知大学').length === 0, '未知校区返回空数组');

// 返回副本：外部改动不影响源数据
spots[0].name = '被改坏了';
ok(spotsOf('北京大学')[0].name === '图书馆门口', '返回副本，源数据不被污染');

// 切换校区：循环到下一个，未知或空值回落到默认校区
ok(nextCampusName('北京大学') === '清华大学', '北京切到清华');
ok(nextCampusName('清华大学') === '北京大学', '清华切回北京（循环）');
ok(nextCampusName('未知大学') === DEFAULT_CAMPUS, '未知校区回落默认');
ok(nextCampusName('') === DEFAULT_CAMPUS, '空值回落默认');

// 第二校区也有三条推荐，理由与第一校区口径一致
const thu = spotsOf('清华大学');
ok(thu.length === 3, '清华大学三条推荐地点');
ok(thu[0].reason === '人流量大' && thu[1].reason === '交通便利' && thu[2].reason === '方便快递', '理由口径一致');

// 常用面交地点展示：已保存值优先（可来自其他校区），未设置回落当前校区首个推荐
const pkuSpots = spotsOf('北京大学');
ok(meetupSpotLabel('紫荆学生公寓', pkuSpots) === '紫荆学生公寓', '已保存地点优先，跨校区也保留');
ok(meetupSpotLabel('', pkuSpots) === '图书馆门口', '未设置回落首个推荐');
ok(meetupSpotLabel('', []) === '', '无推荐且未设置返回空串');

// 是否在推荐列表内：用于选中高亮与「来自其他校区」提示
ok(isSpotListed('图书馆门口', pkuSpots) === true, '本校区地点在列表内');
ok(isSpotListed('紫荆学生公寓', pkuSpots) === false, '其他校区地点不在列表内');
ok(isSpotListed('', pkuSpots) === false, '空串不在列表内');

console.log('CAMPUSFLOW TESTS PASSED · ' + n + ' assertions');
