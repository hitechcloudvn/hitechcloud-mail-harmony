/** A search word offered as a button, as the engine reads it. */
export interface SearchWord {
  word: string;
  name: Resource;
  /** It says how old the mail is: one such word at a time. */
  age?: boolean;
}

export const SEARCH_WORDS: SearchWord[] = [
  { word: 'is:unread', name: $r('app.string.unread') },
  { word: 'is:starred', name: $r('app.string.starred') },
  { word: 'has:attachment', name: $r('app.string.with_files') },
  { word: 'newer_than:7d', name: $r('app.string.this_week'), age: true },
  { word: 'newer_than:30d', name: $r('app.string.this_month'), age: true },
  { word: 'older_than:1y', name: $r('app.string.over_a_year'), age: true },
  { word: 'larger:5M', name: $r('app.string.large_mail') }
];

const AGES: string[] = SEARCH_WORDS.filter((one: SearchWord) => one.age === true).map((one: SearchWord) => one.word);

export function asks(query: string, word: string): boolean {
  return query.split(/\s+/).includes(word);
}

/**
 * `query` with the word, or without it when it is there. Started from the inbox (`inbox`), it looks
 * there alone; when only that is left, nothing is searched for. A word for an age replaces another.
 */
export function toggled(query: string, word: string, inbox: boolean): string {
  let words = query.split(/\s+/).filter((one: string) => one.length > 0);
  if (words.includes(word)) {
    words = words.filter((one: string) => one !== word);
  } else {
    if (words.length === 0 && inbox) {
      words.push('in:inbox');
    }
    if (AGES.includes(word)) {
      words = words.filter((one: string) => !AGES.includes(one));
    }
    words.push(word);
  }
  return words.length === 1 && words[0] === 'in:inbox' ? '' : words.join(' ');
}
