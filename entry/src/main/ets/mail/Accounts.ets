import { Account, Alias } from 'libhitechcloud_mail_harmony.so';

/** What the user calls an account, else its address. */
export function accountName(account: Account | undefined): string {
  if (account === undefined) {
    return '';
  }
  return account.nickname.length > 0 ? account.nickname : account.email;
}

/** The accounts in use: those not turned off. */
export function inUse(accounts: Account[]): Account[] {
  return accounts.filter((one: Account) => !one.off);
}

/** The account new messages are from unless another is picked. */
export function firstChoice(accounts: Account[]): Account | undefined {
  const used = inUse(accounts);
  return used.find((one: Account) => one.isDefault) ?? used[0];
}

/** An address to send from. */
export interface FromChoice {
  accountId: string;
  address: string;
}

/** Every address `accounts` send from, each account's own first. */
export function fromChoices(accounts: Account[]): FromChoice[] {
  const choices: FromChoice[] = [];
  accounts.forEach((account: Account) => {
    choices.push({ accountId: account.id, address: account.email });
    account.aliases.forEach((alias: Alias) => {
      choices.push({ accountId: account.id, address: alias.address });
    });
  });
  return choices;
}
