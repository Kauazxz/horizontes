"""Fecha o pacote exportado num zip verificado. Rode depois de tools/package_release.ps1.

Faz o mesmo que bundle_release.ps1, que exige PowerShell 7. Além do zip para os amigos,
grava uma cópia com nome fixo (Horizontes-windows.zip): é esse o arquivo anexado a cada
versão no GitHub, para o endereço de download não mudar de uma versão para outra.
Uso, na pasta do jogo:  python tools/bundle_release.py
"""
import hashlib
import os
import shutil
import sys
import zipfile

game = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
workspace = os.path.dirname(game)
package = os.path.join(workspace, 'distribuicao', 'Horizontes-0.8')
archive = os.path.join(workspace, 'distribuicao', 'Horizontes-0.8-amigos.zip')
fixed = os.path.join(workspace, 'distribuicao', 'Horizontes-windows.zip')
desktop = os.path.join(os.path.expanduser('~'), 'Desktop', 'Horizontes-0.8-amigos.zip')


def digest(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''):
            h.update(block)
    return h.hexdigest().upper()


for target in ('Verificacao.md', os.path.join('docs', 'verificacao-0.8.md')):
    shutil.copyfile(os.path.join(game, 'docs', 'verificacao-0.8.md'), os.path.join(package, target))

files = []
for root, _dirs, names in os.walk(package):
    for name in names:
        full = os.path.join(root, name)
        relative = os.path.relpath(full, package).replace('\\', '/')
        if relative != 'SHA256SUMS.txt':
            files.append((relative, full))
files.sort()
with open(os.path.join(package, 'SHA256SUMS.txt'), 'w', encoding='utf-8', newline='\r\n') as out:
    for relative, full in files:
        out.write('%s  %s\n' % (digest(full), relative))
files.append(('SHA256SUMS.txt', os.path.join(package, 'SHA256SUMS.txt')))
files.sort()

temporary = archive + '.novo'
with zipfile.ZipFile(temporary, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for relative, full in files:
        z.write(full, 'Horizontes-0.8/' + relative)
with zipfile.ZipFile(temporary) as z:
    for relative, full in files:
        if hashlib.sha256(z.read('Horizontes-0.8/' + relative)).hexdigest().upper() != digest(full):
            sys.exit('Hash divergente: ' + relative)
os.replace(temporary, archive)
shutil.copyfile(archive, fixed)
if os.path.isdir(os.path.dirname(desktop)):
    shutil.copyfile(archive, desktop)
    if digest(archive) != digest(desktop):
        sys.exit('A copia do zip para a area de trabalho divergiu.')
print('Arquivos no zip: %d' % len(files))
print('ZIP verificado: %s (%d bytes)' % (archive, os.path.getsize(archive)))
print('SHA-256 do zip: ' + digest(archive))
print('Anexo da versao: ' + fixed)
