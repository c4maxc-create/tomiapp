"""Prepare explicit Android release signing with safe stage diagnostics."""
import base64
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent.parent
START, END = '// TOMI_SIGNING_START', '// TOMI_SIGNING_END'
BLOCK = r'''// TOMI_SIGNING_START
val tomiReleaseRequested = System.getenv("TOMI_RELEASE_BUILD") == "1"
if (gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) } && !tomiReleaseRequested) {
    error("TOMI release requires explicit verified signing configuration")
}
if (tomiReleaseRequested) {
    android {
        signingConfigs {
            create("tomiRelease") {
                storeFile = file(System.getenv("TOMI_SIGNING_FILE") ?: error("Missing TOMI signing file"))
                storePassword = System.getenv("TOMI_ANDROID_STORE_PASSWORD") ?: error("Missing store password")
                keyAlias = System.getenv("TOMI_ANDROID_KEY_ALIAS") ?: error("Missing key alias")
                keyPassword = System.getenv("TOMI_ANDROID_KEY_PASSWORD") ?: error("Missing key password")
            }
        }
        buildTypes {
            getByName("release") {
                signingConfig = signingConfigs.getByName("tomiRelease")
                isDebuggable = false
            }
        }
    }
}
// TOMI_SIGNING_END
'''

def command(args, env, stage):
    try:
        result = subprocess.run(['keytool', '-J-Duser.language=en', '-J-Duser.country=US', *args],
                               env=env, capture_output=True, timeout=20, check=False)
    except FileNotFoundError:
        raise ValueError('DIAG: keytool is unavailable on the runner (Java is missing or not on PATH).') from None
    except subprocess.TimeoutExpired:
        raise ValueError(f'DIAG: keytool timed out during {stage}.') from None
    if result.returncode:
        raise ValueError(f'DIAG: keytool failed during {stage}; output withheld to protect secrets.')
    return result.stdout


def configure_release(root=ROOT, env=None):
    env = dict(os.environ if env is None else env)
    if env.get('TOMI_RELEASE_BUILD') != '1':
        return {'configured': False}
    required = ['TOMI_ANDROID_KEYSTORE_BASE64', 'TOMI_ANDROID_STORE_PASSWORD',
                'TOMI_ANDROID_KEY_ALIAS', 'TOMI_ANDROID_KEY_PASSWORD', 'TOMI_SIGNING_CERT_SHA256']
    missing = [k for k in required if not env.get(k)]
    if missing:
        raise ValueError('DIAG: missing required signing variable(s): ' + ', '.join(missing))
    alias = env['TOMI_ANDROID_KEY_ALIAS']
    if not re.fullmatch(r'[A-Za-z0-9_.-]{1,80}', alias):
        raise ValueError('DIAG: TOMI_ANDROID_KEY_ALIAS has invalid characters or length.')
    fingerprint = env['TOMI_SIGNING_CERT_SHA256'].replace(':', '').upper()
    if not re.fullmatch(r'[A-F0-9]{64}', fingerprint):
        raise ValueError('DIAG: TOMI_SIGNING_CERT_SHA256 must be 64 hex characters.')
    encoded = ''.join(env['TOMI_ANDROID_KEYSTORE_BASE64'].split())
    if len(encoded) > 1500000:
        raise ValueError('DIAG: encoded keystore exceeds size limit.')
    try:
        content = base64.b64decode(encoded, validate=True)
    except (ValueError, base64.binascii.Error):
        raise ValueError('DIAG: TOMI_ANDROID_KEYSTORE_BASE64 is not valid Base64.') from None
    if not 32 <= len(content) <= 1024 * 1024:
        raise ValueError('DIAG: decoded keystore size is outside accepted range.')
    gradle = Path(root) / 'android/app/build.gradle.kts'
    if not gradle.is_file():
        raise ValueError('DIAG: android/app/build.gradle.kts is missing.')
    directory = Path(tempfile.mkdtemp(prefix='tomi-sign-', dir=env.get('RUNNER_TEMP')))
    keyfile = directory / 'upload.jks'
    try:
        keyfile.write_bytes(content)
        keyfile.chmod(0o600)
        args = ['-keystore', str(keyfile), '-alias', alias, '-storepass:env', 'TOMI_ANDROID_STORE_PASSWORD']
        listing = command(['-list', '-v', *args], env, 'keystore, alias, or store-password check')
        if b'PrivateKeyEntry' not in listing:
            raise ValueError('DIAG: alias is not a PrivateKeyEntry (private signing key).')
        certificate = command(['-exportcert', *args], env, 'certificate export')
        if hashlib.sha256(certificate).hexdigest().upper() != fingerprint:
            raise ValueError('DIAG: certificate SHA256 does not match TOMI_SIGNING_CERT_SHA256.')
        command(['-certreq', *args, '-keypass:env', 'TOMI_ANDROID_KEY_PASSWORD'], env, 'private-key password check')
        text = gradle.read_text(encoding='utf-8')
        text = re.sub(re.escape(START) + r'.*?' + re.escape(END) + r'\n?', '', text, flags=re.S)
        text = re.sub(r'^\s*signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)\s*$', '', text, flags=re.M)
        gradle.write_text(text.rstrip() + '\n\n' + BLOCK, encoding='utf-8')
        if env.get('GITHUB_ENV'):
            with open(env['GITHUB_ENV'], 'a', encoding='utf-8') as output:
                output.write('TOMI_SIGNING_FILE=' + str(keyfile) + '\n')
        return {'configured': True, 'keyfile': str(keyfile), 'certificateSha256': fingerprint}
    except Exception:
        shutil.rmtree(directory, ignore_errors=True)
        raise


def cleanup(env=None):
    env = os.environ if env is None else env
    value = env.get('TOMI_SIGNING_FILE')
    if not value:
        return
    path = Path(value).resolve()
    if path.name != 'upload.jks' or not path.parent.name.startswith('tomi-sign-'):
        raise ValueError('Refused to remove a non-TOMI signing path.')
    if env.get('RUNNER_TEMP') and path.parent.parent != Path(env['RUNNER_TEMP']).resolve():
        raise ValueError('Signing cleanup must stay in runner temporary directory.')
    shutil.rmtree(path.parent)


if __name__ == '__main__':
    import sys
    try:
        if sys.argv[1:] == ['--cleanup']:
            cleanup()
            print('Removed temporary signing material.')
        elif sys.argv[1:]:
            raise ValueError('Unknown release signing option.')
        else:
            result = configure_release()
            print('Verified signing configuration successfully.' if result['configured'] else 'Debug build: release signing is not configured.')
    except Exception as exc:
        message = str(exc)
        if not message.startswith('DIAG:'):
            message = 'DIAG: unexpected error while preparing signing (details withheld).'
        raise SystemExit(message) from None
