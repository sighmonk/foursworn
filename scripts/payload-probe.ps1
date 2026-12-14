[CmdletBinding()]
param(
    [string]$InstancePath = "$env:APPDATA\PrismLauncher\instances\Sighmonk Modpack 1.21.1",
    [string]$WorkDir = "$env:TEMP\payloadprobe",
    [switch]$Install,
    [switch]$Remove
)

# Builds the -javaagent payload probe described in docs/join-disconnect.md and, with
# -Install, points an instance's JvmArgs at it. With -Remove it resets JvmArgs.
#
#   .\scripts\payload-probe.ps1                 # build only, prints the jar path
#   .\scripts\payload-probe.ps1 -Install        # build and attach to the instance
#   .\scripts\payload-probe.ps1 -Remove         # detach (leaves the jar on disk)
#
# The probe prints, for every custom payload the client decodes:
#   P8IN  <payload id>...
#   P8OUT <bytes still unread>
# The P8OUT line with a non-zero value immediately before "Exception caught in
# connection" names the packet that disconnects the player.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$cfgPath = Join-Path $InstancePath 'instance.cfg'

function Set-JvmArgs([string]$Value) {
    if (-not (Test-Path $cfgPath)) { throw "no instance.cfg at $cfgPath" }
    $text = (Get-Content $cfgPath -Raw) -replace '(?m)^JvmArgs=.*$', ('JvmArgs="' + $Value + '"')
    if ($Value -eq '') { $text = (Get-Content $cfgPath -Raw) -replace '(?m)^JvmArgs=.*$', 'JvmArgs=' }
    Set-Content -Path $cfgPath -Value $text -NoNewline
    Select-String -Path $cfgPath -Pattern 'JvmArgs=' | ForEach-Object { $_.Line }
}

if ($Remove) {
    Set-JvmArgs ''
    Write-Output 'probe detached'
    return
}

$asm = Join-Path $env:APPDATA 'PrismLauncher\libraries\org\ow2\asm\asm\9.10.1\asm-9.10.1.jar'
if (-not (Test-Path $asm)) { throw "ASM jar not found: $asm" }

$jdk = $null
$candidates = @()
if ($env:JAVA_HOME) { $candidates += (Join-Path $env:JAVA_HOME 'bin') }
$candidates += (Join-Path $env:APPDATA 'PrismLauncher\java\eclipse_temurin_jre21.0.9+10\bin')
foreach ($root in 'C:\Program Files\Eclipse Adoptium', 'C:\Program Files\Java', 'C:\Program Files\Microsoft') {
    if (Test-Path $root) {
        $candidates += (Get-ChildItem $root -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match 'jdk' } |
            Sort-Object Name -Descending |
            ForEach-Object { Join-Path $_.FullName 'bin' })
    }
}
foreach ($candidate in $candidates) {
    if (Test-Path (Join-Path $candidate 'javac.exe')) { $jdk = $candidate; break }
}
if (-not $jdk) { throw 'no JDK with javac found; install a JDK or set JAVA_HOME' }

$src = Join-Path $WorkDir 'src\payloadprobe'
$classes = Join-Path $WorkDir 'classes'
$fat = Join-Path $WorkDir 'fat'
$jar = Join-Path $WorkDir 'probe.jar'
Remove-Item (Join-Path $WorkDir 'classes'), $fat, $jar -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $src, $classes, $fat | Out-Null

@'
package payloadprobe;

import java.lang.instrument.ClassFileTransformer;
import java.lang.instrument.Instrumentation;
import java.security.ProtectionDomain;

public final class Agent {
    public static void premain(String args, Instrumentation inst) {
        System.err.println("P8 premain");
        inst.addTransformer(new ClassFileTransformer() {
            @Override
            public byte[] transform(ClassLoader loader, String name, Class<?> type,
                    ProtectionDomain domain, byte[] bytes) {
                if (bytes == null) return null;
                if (!"net/minecraft/network/protocol/common/custom/CustomPacketPayload$1".equals(name)) return null;
                return Patcher.patch(bytes);
            }
        });
        System.err.println("P8 installed");
    }

    private Agent() {}
}
'@ | Set-Content (Join-Path $src 'Agent.java') -Encoding utf8

# Prints only JDK calls: a helper class on the agent's loader is invisible to the loader
# that defines the patched class, see docs/join-disconnect.md.
@'
package payloadprobe;

import org.objectweb.asm.ClassReader;
import org.objectweb.asm.ClassVisitor;
import org.objectweb.asm.ClassWriter;
import org.objectweb.asm.MethodVisitor;
import org.objectweb.asm.Opcodes;

public final class Patcher {
    private static final String DEC = "(Lnet/minecraft/network/FriendlyByteBuf;)Lnet/minecraft/network/protocol/common/custom/CustomPacketPayload;";
    private static final String NETTY = "io/netty/buffer/ByteBuf";

    public static byte[] patch(byte[] bytes) {
        ClassReader reader = new ClassReader(bytes);
        ClassWriter writer = new ClassWriter(reader, ClassWriter.COMPUTE_MAXS);
        reader.accept(new ClassVisitor(Opcodes.ASM9, writer) {
            @Override
            public MethodVisitor visitMethod(int access, String method, String desc, String sig, String[] ex) {
                MethodVisitor mv = super.visitMethod(access, method, desc, sig, ex);
                if (!"decode".equals(method) || !DEC.equals(desc)) return mv;
                return new MethodVisitor(Opcodes.ASM9, mv) {
                    @Override
                    public void visitCode() {
                        super.visitCode();
                        begin("P8IN ");
                        super.visitVarInsn(Opcodes.ALOAD, 1);
                        super.visitVarInsn(Opcodes.ALOAD, 1);
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, NETTY, "readerIndex", "()I", false);
                        super.visitVarInsn(Opcodes.ALOAD, 1);
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, NETTY, "readableBytes", "()I", false);
                        super.visitLdcInsn(48);
                        super.visitMethodInsn(Opcodes.INVOKESTATIC, "java/lang/Math", "min", "(II)I", false);
                        super.visitFieldInsn(Opcodes.GETSTATIC, "java/nio/charset/StandardCharsets", "UTF_8", "Ljava/nio/charset/Charset;");
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, NETTY, "toString", "(IILjava/nio/charset/Charset;)Ljava/lang/String;", false);
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/lang/StringBuilder", "append", "(Ljava/lang/String;)Ljava/lang/StringBuilder;", false);
                        end();
                    }

                    @Override
                    public void visitInsn(int opcode) {
                        if (opcode == Opcodes.ARETURN) {
                            begin("P8OUT ");
                            super.visitVarInsn(Opcodes.ALOAD, 1);
                            super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, NETTY, "readableBytes", "()I", false);
                            super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/lang/StringBuilder", "append", "(I)Ljava/lang/StringBuilder;", false);
                            end();
                        }
                        super.visitInsn(opcode);
                    }

                    private void begin(String text) {
                        super.visitFieldInsn(Opcodes.GETSTATIC, "java/lang/System", "err", "Ljava/io/PrintStream;");
                        super.visitTypeInsn(Opcodes.NEW, "java/lang/StringBuilder");
                        super.visitInsn(Opcodes.DUP);
                        super.visitMethodInsn(Opcodes.INVOKESPECIAL, "java/lang/StringBuilder", "<init>", "()V", false);
                        super.visitLdcInsn(text);
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/lang/StringBuilder", "append", "(Ljava/lang/String;)Ljava/lang/StringBuilder;", false);
                    }

                    private void end() {
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/lang/StringBuilder", "toString", "()Ljava/lang/String;", false);
                        super.visitMethodInsn(Opcodes.INVOKEVIRTUAL, "java/io/PrintStream", "println", "(Ljava/lang/String;)V", false);
                    }
                };
            }
        }, 0);
        return writer.toByteArray();
    }

    private Patcher() {}
}
'@ | Set-Content (Join-Path $src 'Patcher.java') -Encoding utf8

& (Join-Path $jdk 'javac.exe') --release 21 -cp $asm -d $classes (Join-Path $src 'Agent.java') (Join-Path $src 'Patcher.java')
if ($LASTEXITCODE -ne 0) { throw 'javac failed' }

Copy-Item (Join-Path $classes 'payloadprobe') $fat -Recurse -Force
Push-Location $fat
& (Join-Path $jdk 'jar.exe') xf $asm
Pop-Location
"Premain-Class: payloadprobe.Agent`r`n" | Set-Content (Join-Path $WorkDir 'manifest.txt') -Encoding ascii -NoNewline
Push-Location $fat
& (Join-Path $jdk 'jar.exe') cfm $jar (Join-Path $WorkDir 'manifest.txt') payloadprobe org
Pop-Location
if ($LASTEXITCODE -ne 0) { throw 'jar failed' }

Write-Output "probe: $jar"

if ($Install) {
    Set-JvmArgs ('-javaagent:' + ($jar -replace '\\', '/'))
    Write-Output 'probe attached; launch with the instance button (not --launch)'
}
