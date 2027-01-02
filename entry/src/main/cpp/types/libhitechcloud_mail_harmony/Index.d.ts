// What native/src/lib.rs exports. A promise rejects with `kind: words` (mail/MailError.ets).

export interface Account {
  id: string;
  email: string;
  /** What the user calls it; empty shows the address. */
  nickname: string;
  /** The name its mail goes out with (Gmail uses its own). */
  senderName: string;
  isDefault: boolean;
  /** 'google' or 'microsoft' when it signs in on the provider's page, else none. */
  provider?: string;
  /** Turned off: kept, but not checked, listed or sent from. */
  off: boolean;
  aliases: Alias[];
  alwaysBcc: string[];
}

/** Another address an account sends from. */
export interface Alias {
  address: string;
  name: string;
  /** Kept by the provider: it is taken off there. */
  fromProvider: boolean;
}

/** A folder or label of the user's: its whole path, 'Parent/Child'. */
export interface Folder {
  id: string;
  name: string;
  /** The mail in it stays when it is deleted, as a label's does: a folder's goes with it. */
  keepsMail: boolean;
}

/** A note, with the conversation it is on. */
export interface NoteRow {
  accountId: string;
  threadId: string;
  subject: string;
  text: string;
  updatedMs: number;
}

/** How many conversations are unread (of Drafts, how many there are). */
export interface MailboxCount {
  mailbox: string;
  count: number;
}

/** A mailto: link as a message to write. */
export interface Mailto {
  to: string;
  cc: string;
  bcc: string;
  subject: string;
  body: string;
}

export interface MailServer {
  host: string;
  port: number;
  /** 'tls' or 'startTls'. */
  security: string;
}

export interface MailServers {
  username: string;
  imap: MailServer;
  smtp: MailServer;
  smtpUsername?: string;
}

export interface Discovery {
  /** 'servers', 'google' (servers that take an app password), 'oauth' or 'unknown'. */
  kind: string;
  servers?: MailServers;
  provider?: string;
}

export interface MailboxEntry {
  /** 'inbox', 'starred', 'important', 'snoozed', 'reminders', 'drafts', 'sent', 'done', 'allMail', 'spam', 'trash' or 'label:<id>'. */
  mailbox: string;
  name?: string;
}

export interface ThreadRow {
  id: string;
  /** The account it is in, where several are listed together. */
  accountId?: string;
  sender: string;
  senderAddress?: string;
  subject: string;
  snippet: string;
  timestampMs: number;
  messageCount: number;
  unread: boolean;
  starred: boolean;
  hasAttachments: boolean;
  /** 'pass', 'fail' or 'unknown'. */
  authenticity: string;
  /** The one address the conversation is with, in a list that groups mail by sender. */
  correspondent?: string;
  /** Its latest message was marked as of high importance by its sender. */
  urgent: boolean;
  /** In Snoozed and Reminders, when it comes back, or is looked at for a reply. */
  untilMs?: number;
}

export interface ThreadPage {
  threads: ThreadRow[];
  nextPage?: string;
}

export interface Person {
  name: string;
  address: string;
}

export interface Attachment {
  messageId: string;
  attachmentId: string;
  name: string;
  mime: string;
  size: number;
}

export interface Security {
  /** 'smime' or 'openPgp'. */
  scheme: string;
  /** 'trusted', 'untrusted', 'mismatch' or 'invalid'; none when it is not signed. */
  signature?: string;
  signerName?: string;
  signerAddresses: string[];
  issuer?: string;
  expiresMs?: number;
  fingerprint?: string;
  /** 'none', 'decrypted' or 'locked'. */
  encryption: string;
}

export interface Message {
  /** What startAnswer finds it by. */
  key: string;
  from: Person;
  to: Person[];
  cc: Person[];
  replyTo?: Person;
  timestampMs: number;
  snippet: string;
  text: string;
  html?: string;
  attachments: Attachment[];
  authenticity: string;
  unread: boolean;
  /** A link that leaves the mailing list it came from. */
  unsubscribe?: string;
  /** That link can be asked without opening its page (leaveList). */
  oneClick: boolean;
  security?: Security;
}

export interface MailThread {
  id: string;
  messages: Message[];
  /** The sign-in code its latest message gives. */
  code?: string;
}

export interface VerifiedMark {
  organisation: string;
  domain: string;
  issuer: string;
}

export interface SenderPicture {
  bytes: Uint8Array;
  mark?: VerifiedMark;
}

export interface OutgoingFile {
  name: string;
  mime: string;
  bytes: Uint8Array;
}

/** What a message answers: given with an answer or a draft, and handed back as it was. */
export interface ReplyRef {
  threadId: string;
  messageId: string;
  references: string[];
}

export interface Protection {
  sign: boolean;
  encrypt: boolean;
  /** 'smime' or 'openPgp'. */
  scheme: string;
}

export interface OutgoingMessage {
  to: string;
  cc: string;
  bcc: string;
  subject: string;
  /** What was written, without the signature and the quote. */
  body: string;
  /** The signature's HTML. */
  signature?: string;
  quoted?: string;
  files: OutgoingFile[];
  kept: Attachment[];
  reply?: ReplyRef;
  protection?: Protection;
  /** The account's address or an alias. None: its own. */
  from?: string;
  /** Of high importance, which the recipient's app marks. */
  urgent: boolean;
}

/** What the composer opens with: a new message, an answer or a saved draft. */
export interface Start {
  to: string;
  cc: string;
  bcc: string;
  subject: string;
  body: string;
  signature?: string;
  quoted?: string;
  kept: Attachment[];
  reply?: ReplyRef;
  draftId?: string;
  /** None for an account with neither a certificate nor a key. */
  protection?: Protection;
  /** The address it starts from. None: the account's own. */
  from?: string;
  /** A draft saved as of high importance. */
  urgent: boolean;
}

export interface HeldSend {
  id: number;
  /** When to call deliver: until then undoSend takes it back. */
  deliverAtMs: number;
}

export interface Scheduled {
  draftId: string;
  atMs: number;
  subject: string;
}

export interface AllInboxes {
  threads: ThreadRow[];
  failedAccounts: number;
}

export interface SnoozeTime {
  /** 'laterToday', 'inThreeHours', 'tomorrow', 'tomorrowEvening', 'thisWeekend', 'nextWeek', 'noReplyInThreeDays' or 'noReplyInAWeek'. */
  kind: string;
  untilMs: number;
  onlyIfNoReply: boolean;
}

export interface SignIn {
  id: string;
  url: string;
}

export interface Certificate {
  name: string;
  addresses: string[];
  issuer: string;
  expiresMs: number;
  fingerprint: string;
}

export interface AccountSecurity {
  certificate?: Certificate;
  sign: boolean;
  encrypt: boolean;
}

export interface Preferences {
  loadImages: boolean;
  quoteReplies: boolean;
  undoSendSeconds: number;
  /** Asks before sending a message that speaks of a file and has none. */
  attachmentReminder: boolean;
  /** The conversations with one sender share a row. */
  groupBySender: boolean;
  gravatar: boolean;
  websiteIcons: boolean;
}

export const coreVersion: () => string;
export const open: (dataDir: string, cacheDir: string) => Promise<void>;
export const flush: () => Promise<boolean>;
export const accounts: () => Account[];
export const discoverServers: (email: string) => Promise<Discovery>;
export const addImapAccount: (email: string, servers: MailServers, password: string) => Promise<Account>;
export const removeAccount: (accountId: string) => Promise<void>;
export const mailboxes: (accountId: string) => Promise<MailboxEntry[]>;
export const cachedThreads: (accountId: string, mailbox: string) => Promise<ThreadRow[]>;
export const refreshMailbox: (accountId: string, mailbox: string) => Promise<ThreadPage>;
export const loadMore: (accountId: string, mailbox: string, page: string) => Promise<ThreadPage>;
export const search: (accountId: string, query: string, page?: string) => Promise<ThreadPage>;
export const cachedThread: (accountId: string, threadId: string, subject: string) => Promise<MailThread | null>;
export const readThread: (accountId: string, threadId: string, subject: string) => Promise<MailThread>;
export const apply: (accountId: string, threadId: string, action: string) => Promise<boolean>;
export const senderPicture: (address: string, authenticity: string, pixels: number) => Promise<SenderPicture | null>;
export const downloadAttachment: (accountId: string, messageId: string, attachmentId: string) => Promise<Uint8Array>;
export const catchUp: (accountId: string) => Promise<void>;
export const resumeUnsent: (accountId: string) => Promise<void>;

export const cachedAllInboxes: () => Promise<ThreadRow[]>;
export const allInboxes: (perAccount: number) => Promise<AllInboxes>;
export const snoozeTimes: () => SnoozeTime[];
export const snooze: (accountId: string, threadId: string, untilMs: number, onlyIfNoReply: boolean) => Promise<void>;
export const unsnooze: (accountId: string, threadId: string) => Promise<void>;
/** Whether any snoozed mail came back. */
export const doDue: (accountId: string) => Promise<boolean>;
export const blockSender: (accountId: string, address: string) => Promise<void>;
export const unblockSender: (accountId: string, address: string) => Promise<void>;
export const blockedSenders: (accountId: string) => Promise<string[]>;
export const moveTo: (accountId: string, threadId: string, to: string, from: string) => Promise<void>;

export const startMessage: (accountId: string) => Promise<Start>;
/** kind: 'reply', 'replyAll' or 'forward'. */
export const startAnswer: (accountId: string, threadId: string, messageKey: string, kind: string, dateText: string) => Promise<Start>;
export const openDraft: (accountId: string, threadId: string) => Promise<Start>;
export const saveDraft: (accountId: string, draftId: string | undefined, message: OutgoingMessage) => Promise<string>;
export const deleteDraft: (accountId: string, draftId: string) => Promise<void>;
export const queueSend: (accountId: string, message: OutgoingMessage, draftId?: string) => Promise<HeldSend>;
export const undoSend: (id: number) => Promise<boolean>;
/** 'sent', 'waiting', 'unsure' or 'gone'. */
export const deliver: (id: number) => Promise<string>;
export const sendLaterTimes: () => number[];
export const scheduleSend: (accountId: string, message: OutgoingMessage, draftId: string | undefined, atMs: number) => Promise<Scheduled>;
export const scheduledSends: (accountId: string) => Promise<Scheduled[]>;
export const cancelScheduled: (accountId: string, draftId: string) => Promise<void>;
export const suggestContacts: (accountId: string, query: string, present: string[]) => Promise<Person[]>;

/** provider: 'google' or 'microsoft'. */
export const beginSignIn: (provider: string, accountId?: string) => Promise<SignIn>;
export const finishSignIn: (provider: string, id: string, callback: string) => Promise<Account>;
export const cancelSignIn: (id: string) => void;
export const accountSecurity: (accountId: string) => Promise<AccountSecurity>;
export const importCertificate: (accountId: string, file: Uint8Array, password: string) => Promise<Certificate>;
export const removeCertificate: (accountId: string) => Promise<void>;
export const setDefaultProtection: (accountId: string, sign: boolean, encrypt: boolean) => Promise<void>;
export const signatureText: (accountId: string) => Promise<string>;
export const setSignatureText: (accountId: string, text: string) => Promise<void>;
export const preferences: () => Preferences;
export const setPreferences: (preferences: Preferences) => Promise<void>;

export interface Filter {
  /** Empty for a new one. */
  id: string;
  query: string;
  archive: boolean;
  markRead: boolean;
  star: boolean;
  trash: boolean;
  /** The label to add or folder to move to: 'label:<id>'. */
  folder?: string;
}

export interface Template {
  id: string;
  name: string;
  subject: string;
  text: string;
}

/** What importing a settings file does. */
export interface BackupReview {
  accounts: string[];
  /** Accounts it adds, to sign in to again. */
  added: string[];
  filters: number;
  trashFilters: number;
  templates: number;
}

/** The ids of the threads it could not be made for. */
export const applyMany: (accountId: string, threadIds: string[], action: string) => Promise<string[]>;
/** mailbox: 'trash' or 'spam'. */
export const emptyBin: (accountId: string, mailbox: string) => Promise<number>;

export const gatekeeperOn: (accountId: string) => Promise<boolean>;
export const setGatekeeper: (accountId: string, on: boolean) => Promise<void>;
/** Who waits, of one account or all; `look` asks the servers first. */
export const gatekeeperWaiting: (accountId: string | undefined, look: boolean) => Promise<ThreadRow[]>;
export const answerSender: (accountId: string, address: string, letIn: boolean) => Promise<void>;
export const undoSenderAnswer: (accountId: string, address: string) => Promise<void>;

export const filters: (accountId: string) => Promise<Filter[]>;
export const saveFilter: (accountId: string, filter: Filter) => Promise<Filter>;
/** How many conversations already there it changed. */
export const applyFilter: (accountId: string, filterId: string) => Promise<number>;
export const deleteFilter: (accountId: string, filterId: string) => Promise<void>;
export const filterSearch: (from: string, to: string, subject: string, words: string, attachment: boolean) => string;

export const note: (accountId: string, threadId: string) => Promise<string>;
export const setNote: (accountId: string, threadId: string, text: string, subject: string) => Promise<string>;

export const templates: () => Template[];
export const templateExists: (name: string) => boolean;
export const saveTemplate: (name: string, untitled: string, subject: string, text: string) => Promise<void>;
export const renameTemplate: (id: string, name: string) => Promise<void>;
export const deleteTemplate: (id: string) => Promise<void>;

export const parseTime: (text: string, monthFirst: boolean) => number | null;
export const timeExamples: (english: boolean) => string;
export const mentionsAttachment: (written: string, language: string) => boolean;

export const settingsFileName: () => string;
export const exportSettings: () => Promise<Uint8Array>;
export const reviewSettings: (file: Uint8Array) => Promise<BackupReview>;
export const importSettings: (file: Uint8Array) => Promise<BackupReview>;
export const updatePassword: (accountId: string, password: string) => Promise<Account>;

export const reschedule: (accountId: string, draftId: string, atMs: number) => Promise<void>;
/** 'sent', 'unsure' or 'gone'. */
export const sendScheduledNow: (accountId: string, draftId: string) => Promise<string>;

export const setNickname: (accountId: string, nickname: string) => Promise<void>;
export const setSenderName: (accountId: string, name: string) => Promise<void>;
export const setDefaultAccount: (accountId: string) => Promise<void>;
/** Whether it is on now: the last account on stays on. */
export const turnAccount: (accountId: string, on: boolean) => Promise<boolean>;
/** The addresses kept of those typed. */
export const setAlwaysBcc: (accountId: string, typed: string) => Promise<string[]>;
export const addAlias: (accountId: string, address: string, name: string) => Promise<void>;
export const removeAlias: (accountId: string, address: string) => Promise<void>;
export const refreshAliases: (accountId: string) => Promise<Alias[]>;
/** In bytes. */
export const accountStorage: (accountId: string) => Promise<number>;
export const clearAccountMail: (accountId: string) => Promise<void>;
/** The signature's HTML of mail from this address. */
export const signatureOf: (accountId: string, from?: string) => string | null;

export const folders: (accountId: string) => Promise<Folder[]>;
export const createFolder: (accountId: string, name: string) => Promise<void>;
export const renameFolder: (accountId: string, folderId: string, name: string) => Promise<void>;
export const deleteFolder: (accountId: string, folderId: string) => Promise<void>;

/** Of one account, or of all; an empty query finds every note. */
export const searchNotes: (accountId: string | undefined, query: string) => Promise<NoteRow[]>;

export const mailboxCounts: (accountId: string, look: boolean) => Promise<MailboxCount[]>;
/** Whether a message's pictures load by themselves, and what keepPicturesFrom takes to have them do so. */
export interface PictureRule {
  load: boolean;
  /** The sender's address; none where keeping it would change nothing for this message. */
  sender?: string;
  /** The same for everyone at their domain. */
  domain?: string;
}

/** For a message from this address, with its 'pass', 'fail' or 'unknown'. */
export const picturesFor: (address: string, authenticity: string) => PictureRule;
/** The senders and domains whose pictures load although the others' do not. */
export const picturesFrom: () => string[];
/** Loads the pictures of an address or domain from now on, or no more. */
export const keepPicturesFrom: (entry: string, on: boolean) => Promise<void>;
/** Asks a mailing list to stop, at the link of a message that is oneClick: false when its page is needed. */
export const leaveList: (link: string) => Promise<boolean>;

/** The action that undoes this one. */
export const undoing: (action: string) => string | null;

export const parseMailto: (link: string) => Mailto | null;
