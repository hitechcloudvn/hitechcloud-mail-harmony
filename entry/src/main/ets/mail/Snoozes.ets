import { SnoozeTime, snoozeTimes } from 'libhitechcloud_mail_harmony.so';
import { TimeChoice } from '../views/TimeSheet';

function words(kind: string): Resource | undefined {
  switch (kind) {
    case 'laterToday':
      return $r('app.string.snooze_later_today');
    case 'inThreeHours':
      return $r('app.string.snooze_three_hours');
    case 'tomorrow':
      return $r('app.string.snooze_tomorrow');
    case 'tomorrowEvening':
      return $r('app.string.snooze_tomorrow_evening');
    case 'thisWeekend':
      return $r('app.string.snooze_weekend');
    case 'nextWeek':
      return $r('app.string.snooze_next_week');
    case 'noReplyInThreeDays':
      return $r('app.string.remind_three_days');
    case 'noReplyInAWeek':
      return $r('app.string.remind_week');
    default:
      return undefined;
  }
}

/** The engine's snooze times for now, in the app's words. */
export function snoozeChoices(): TimeChoice[] {
  return snoozeTimes().map((time: SnoozeTime): TimeChoice => {
    return { words: words(time.kind), atMs: time.untilMs, onlyIfNoReply: time.onlyIfNoReply };
  });
}
