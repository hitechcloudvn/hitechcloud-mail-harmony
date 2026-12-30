import { RowState } from '../views/ThreadRowView';

/** Where Settings says, in AppStorage, whether mail is grouped by sender. */
export const GROUP_BY_SENDER = 'groupBySender';

/** A line of a list: a conversation, or the one that stands for all with a sender. */
export class ListLine {
  /** The conversation; the newest of a group. */
  readonly row: RowState;
  /** A group's conversations, newest first; none on a conversation's own line. */
  readonly group: RowState[];
  /** The group shows its conversations below. */
  readonly open: boolean;
  /** It is one of those below. */
  readonly inside: boolean;

  constructor(row: RowState, group: RowState[] = [], open: boolean = false, inside: boolean = false) {
    this.row = row;
    this.group = group;
    this.open = open;
    this.inside = inside;
  }

  get unread(): boolean {
    return this.group.some((row: RowState) => row.unread);
  }

  /** All of them are among those chosen. */
  get chosen(): boolean {
    return this.group.every((row: RowState) => row.chosen);
  }

  /** What makes a line another one to the list. */
  get key(): string {
    if (this.group.length === 0) {
      return `${this.inside} ${this.row.key}`;
    }
    const second = this.group[1];
    return `group ${this.group.length} ${this.open} ${this.unread} ${this.chosen} ${this.row.key} ${second.key}`;
  }
}

/**
 * The lines `rows` are shown on: the conversations with one sender share the line of the
 * newest, where there are two or more, and follow it once it is `open` (by address).
 */
export function linesOf(rows: RowState[], open: string[]): ListLine[] {
  const groups = new Map<string, RowState[]>();
  rows.forEach((row: RowState) => {
    if (row.correspondent !== '') {
      const group = groups.get(row.correspondent);
      if (group === undefined) {
        groups.set(row.correspondent, [row]);
      } else {
        group.push(row);
      }
    }
  });
  const lines: ListLine[] = [];
  rows.forEach((row: RowState) => {
    const group = groups.get(row.correspondent) ?? [];
    if (group.length < 2) {
      lines.push(new ListLine(row));
    } else if (group[0] === row) {
      const isOpen = open.includes(row.correspondent);
      lines.push(new ListLine(row, group, isOpen));
      if (isOpen) {
        group.forEach((one: RowState) => {
          lines.push(new ListLine(one, [], false, true));
        });
      }
    }
  });
  return lines;
}
