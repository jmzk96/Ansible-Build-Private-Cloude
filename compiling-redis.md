# Installation von Redis 6 unter CentOS 7

Die Installation von Redis 6.0.1 unter CentOS 7 ist ein wenig trickreich. Denn zum Kompilieren wird der GCC-Compiler in Version 9.3 benötigt. Im ersten Schritt sollte daher geprüft werden, ob diese Voraussetzung erfüllt ist.

Einige der Befehle müssen mit `sudo` ausgeführt werden. Dies wird immer direkt angegeben.

```
gcc -v
Using built-in specs.
COLLECT_GCC=gcc
COLLECT_LTO_WRAPPER=/usr/libexec/gcc/x86_64-redhat-linux/4.8.5/lto-wrapper
Target: x86_64-redhat-linux
Configured with: ../configure --prefix=/usr --mandir=/usr/share/man --infodir=/usr/share/info --with-bugurl=http://bugzilla.redhat.com/bugzilla --enable-bootstrap --enable-shared --enable-threads=posix --enable-checking=release --with-system-zlib --enable-__cxa_atexit --disable-libunwind-exceptions --enable-gnu-unique-object --enable-linker-build-id --with-linker-hash-style=gnu --enable-languages=c,c++,objc,obj-c++,java,fortran,ada,go,lto --enable-plugin --enable-initfini-array --disable-libgcj --with-isl=/builddir/build/BUILD/gcc-4.8.5-20150702/obj-x86_64-redhat-linux/isl-install --with-cloog=/builddir/build/BUILD/gcc-4.8.5-20150702/obj-x86_64-redhat-linux/cloog-install --enable-gnu-indirect-function --with-tune=generic --with-arch_32=x86-64 --build=x86_64-redhat-linux
Thread model: posix
gcc version 4.8.5 20150623 (Red Hat 4.8.5-39) (GCC)
```

In diesem Fall ist die installierte Version von GCC nur Version 4.8.5. Daher muss die neuere Version erst installiert werden.

Es muss außerdem noch das Paket `openssl-devel` installiert werden, damit Redis mit Unterstützung für TLS kompiliert werden kann.



```
sudo yum -y install centos-release-scl
sudo yum -y install devtoolset-9-gcc devtoolset-9-gcc-c++ devtoolset-9-binutils
sudo yum -y install openssl-devel
```

Durch `scl` kann temporär GCC in Version 9.3 verwendet werden.


Jetzt sind alle Vorbereitungen getroffen.

Zunächst müssen der Redis Code heruntergeladen und die Abhängigkeiten von Redis kompiliert werden. Dazu werden im Ordner `deps` die benötigten Pakete kompiliert.

```
cd ~
REDIS_VERSION=6.0.9
wget http://download.redis.io/releases/redis-${REDIS_VERSION}.tar.gz
tar xzf redis-${REDIS_VERSION}.tar.gz
cd redis-${REDIS_VERSION}/deps

scl enable devtoolset-9 bash
make hiredis jemalloc linenoise lua
```

Anschließend kann Redis kompiliert werden. Dabei sollte `<cores>` durch die Anzahl der verfügbaren CPU-Kerne ersetzt werden.

```
CPU_CORES=2
cd ..
make BUILD_TLS=yes -j${CPU_CORES}
```

Die kompilierten Binaries befinden sich unter `src` und können nun an die gewünschte Stelle im System verschoben werden. Alternativ können sie mittels `# make install` installiert werden.

```
sudo make install
```

Die Binaries werden anschließend eingepackt und im Repository auf dem Utility Server abgelegt.

ACHTUNG! Die Ansible Playbooks für die Installation gehen davon aus, dass die redis Binaries OHNE Pfadangabe eingepackt werden!

```
BIN_DIR=${HOME}/redis-${REDIS_VERSION}
mkdir ${BIN_DIR}

cd src 
cp redis-server ${BIN_DIR}
cp redis-benchmark ${BIN_DIR}
cp redis-cli ${BIN_DIR}
cp redis-check-rdb ${BIN_DIR}
cp redis-check-aof ${BIN_DIR}
  
cd ${HOME}
tar czf redis-${REDIS_VERSION}-bin-centos7.tar.gz -C redis-${REDIS_VERSION}-bin-centos7 .

scp redis-${REDIS_VERSION}-bin-centos7.tar.gz 192.168.130.250:/var/www/html/nosql-repos/redis/

```



#### Hinweis: Treten bei der Installation Fehler auf, sollten `make clean` und `make distclean` ausgeführt werden.

