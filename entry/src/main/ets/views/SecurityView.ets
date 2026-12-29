import { Security } from 'libhitechcloud_mail_harmony.so';
import { longDate } from '../mail/Dates';

/**
 * Whether a message was signed (S/MIME or OpenPGP) and by whom, as the engine checked it. Only
 * a trusted signature is green; tapping shows the certificate.
 */
@Component
export struct SecurityView {
  @Prop security: Security;
  @State private open: boolean = false;

  private title(): Resource {
    if (this.security.encryption === 'locked') {
      return $r('app.string.seal_locked');
    }
    const opened = this.security.encryption === 'decrypted';
    switch (this.security.signature) {
      case 'trusted':
        return opened ? $r('app.string.seal_signed_encrypted') : $r('app.string.seal_signed');
      case 'untrusted':
        return $r('app.string.seal_untrusted');
      case 'mismatch':
        return $r('app.string.seal_mismatch');
      case 'invalid':
        return $r('app.string.seal_invalid');
      default:
        return $r('app.string.seal_encrypted');
    }
  }

  private detail(): Resource {
    if (this.security.encryption === 'locked') {
      return $r('app.string.seal_locked_detail');
    }
    switch (this.security.signature) {
      case 'trusted':
        return $r('app.string.seal_signed_detail');
      case 'untrusted':
        return $r('app.string.seal_untrusted_detail');
      case 'mismatch':
        return $r('app.string.seal_mismatch_detail');
      case 'invalid':
        return $r('app.string.seal_invalid_detail');
      default:
        return $r('app.string.seal_encrypted_detail');
    }
  }

  private tint(): Resource {
    if (this.security.encryption === 'locked') {
      return $r('app.color.text_secondary');
    }
    switch (this.security.signature) {
      case 'trusted':
        return $r('app.color.good');
      case 'untrusted':
        return $r('app.color.warning');
      case 'mismatch':
      case 'invalid':
        return $r('app.color.bad');
      default:
        return $r('app.color.text_secondary');
    }
  }

  @Builder
  private fact(name: Resource, value: string) {
    Column() {
      Text(name).fontSize(12).fontColor($r('app.color.text_secondary'))
      Text(value).fontSize(14).fontColor($r('app.color.text_primary')).copyOption(CopyOptions.LocalDevice)
    }
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: 8 }) {
      Row({ space: 6 }) {
        Image($r('app.media.seal')).width(16).height(16).fillColor(this.tint())
        Text(this.title()).fontSize(13).fontColor(this.tint())
        Text(this.security.scheme === 'smime' ? 'S/MIME' : 'OpenPGP')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
      }
      if (this.open) {
        Text(this.detail()).fontSize(13).fontColor($r('app.color.text_primary'))
        if (this.security.signerName !== undefined || this.security.signerAddresses.length > 0) {
          this.fact($r('app.string.signed_by'),
            [this.security.signerName ?? '', this.security.signerAddresses.join(', ')]
              .filter((part: string) => part.length > 0).join('\n'))
        }
        if (this.security.issuer !== undefined) {
          this.fact($r('app.string.issued_by'), this.security.issuer)
        }
        if (this.security.expiresMs !== undefined) {
          this.fact($r('app.string.expires'), longDate(this.security.expiresMs))
        }
        if (this.security.fingerprint !== undefined) {
          this.fact($r('app.string.fingerprint'), this.security.fingerprint)
        }
      }
    }
    .alignItems(HorizontalAlign.Start)
    .padding(10)
    .borderRadius(10)
    .backgroundColor($r('app.color.surface'))
    .onClick(() => {
      this.open = !this.open;
    })
  }
}
