// What native/src/lib.rs exports. A promise rejects with `kind: words` (mail/MailError.ets).

export interface Account {
  id: string;
  email: string;
  name: string;
  isDefault: boolean;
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
  /** 'inbox', 'starred', 'important', 'drafts', 'sent', 'done', 'allMail', 'spam', 'trash' or 'label:<id>'. */
  mailbox: string;
  name?: string;
}

export interface ThreadRow {
  id: string;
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
  key: string;
  from: Person;
  to: Person[];
  cc: Person[];
  replyTo?: Person;
  messageId: string;
  timestampMs: number;
  snippet: string;
  text: string;
  html?: string;
  attachments: Attachment[];
  authenticity: string;
  unread: boolean;
  security?: Security;
}

export interface MailThread {
  id: string;
  messages: Message[];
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

export interface OutgoingMessage {
  to: string;
  cc: string;
  bcc: string;
  subject: string;
  body: string;
  replyThreadId?: string;
  replyMessageId?: string;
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
export const cachedThread: (accountId: string, threadId: string) => Promise<MailThread | null>;
export const readThread: (accountId: string, threadId: string) => Promise<MailThread>;
export const apply: (accountId: string, threadId: string, action: string) => Promise<boolean>;
export const senderPicture: (address: string, authenticity: string, pixels: number) => Promise<SenderPicture | null>;
export const downloadAttachment: (accountId: string, messageId: string, attachmentId: string) => Promise<Uint8Array>;
/** 'sent', 'waiting' or 'unsure'. */
export const send: (accountId: string, message: OutgoingMessage) => Promise<string>;
export const catchUp: (accountId: string) => Promise<void>;
export const resumeUnsent: (accountId: string) => Promise<void>;
