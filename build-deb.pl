#!/usr/bin/perl
# build-deb.pl - build the mc3-display .deb from the files of this repository (one source: the package takes them as is).
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));
use FindBin;
use File::Path qw(make_path remove_tree);
use File::Copy qw(copy);
use Getopt::Long qw(:config no_ignore_case bundling);
use Pod::Usage;
use POSIX qw(strftime setlocale LC_TIME);
use Time::HiRes qw(time);

our $VERSION = q{1.1.0};

my %opt = (out => "$FindBin::Bin/dist");
GetOptions(\%opt, 'help|h', 'usage', 'version|V', 'out=s', 'lintian!')
	or pod2usage(-verbose => 99, -sections => [q{SYNOPSIS}], -exitval => 2, -output => \*STDERR);
pod2usage(-verbose => 2, -exitval => 0, -noperldoc => 1) if $opt{help};
pod2usage(-verbose => 99, -sections => [q{SYNOPSIS}], -exitval => 0) if $opt{usage};
if ($opt{version}) {
	print "build-deb.pl (mc3-display) $VERSION\nCopyright (C) 2026 Sergey Kovalev\n",
		"This is free software; you can redistribute it and/or modify it under\n",
		"the same terms as the Perl 5 programming language system itself.\n";
	exit 0;
}
$opt{lintian} //= 1;

for my $tool (qw(dpkg-deb pod2man gzip)) {
	system("command -v $tool >/dev/null 2>&1") == 0 or die "build-deb.pl: $tool not found → sudo apt install dpkg-dev perl\n";
}

my $R = $FindBin::Bin;
my %SRC = (
	'usr/bin/mc3-display'                           => ["$R/mc3-display", 0755],
	'usr/bin/mc3-display-alarm'                     => ["$R/mc3-display-alarm", 0755],
	'usr/lib/systemd/user/mc3-display-alarm.service' => ["$R/systemd/mc3-display-alarm.service", 0644],
	'usr/lib/modules-load.d/mc3-display.conf'      => ["$R/modules-load/mc3-display.conf", 0644],
	'usr/lib/udev/rules.d/60-thermalright-mc3.rules' => ["$R/udev/60-thermalright-mc3.rules", 0644],
	'usr/lib/systemd/system/mc3-display.service'    => ["$R/systemd/mc3-display.service", 0644],
	'etc/default/mc3-display'                       => ["$R/default/mc3-display", 0644],
	'usr/share/doc/mc3-display/README.md'           => ["$R/README.md", 0644],
);
-e $_->[0] or die "build-deb.pl: missing $_->[0]\n" for values %SRC;

open my $sh, '<', "$R/mc3-display" or die;
my ($ver) = map { /^our \$VERSION = q\{([\d.]+)\};/ ? $1 : () } <$sh>;
close $sh;
$ver or die "build-deb.pl: our \$VERSION not found in mc3-display\n";

my $pkg  = 'mc3-display';
my $name = 'Sergey Kovalev';
my $mail = (`git -C $R config user.email 2>/dev/null` =~ /(\S+)/)[0] // 'root@localhost';
my $root = "$opt{out}/$pkg\_$ver\_all";
my $t0   = time;
umask 022;    # directories 0755, files 0644 - as Debian requires

remove_tree($root);
for my $dst (sort keys %SRC) {
	(my $dir = "$root/$dst") =~ s{/[^/]+$}{};
	make_path($dir);
	copy($SRC{$dst}[0], "$root/$dst") or die "copy $dst: $!\n";
	chmod $SRC{$dst}[1], "$root/$dst";
}
make_path("$root/DEBIAN", "$root/usr/share/man/man1");

for my $prog (qw(mc3-display mc3-display-alarm)) {
	system('pod2man', '--utf8', '--section=1', "--release=$ver", '--center=mc3-display', "--name=\U$prog", "$R/$prog",
		"$root/usr/share/man/man1/$prog.1") == 0 or die "build-deb.pl: pod2man $prog failed\n";
	system('gzip', '-9n', "$root/usr/share/man/man1/$prog.1") == 0 or die "gzip\n";
}

spew("$root/usr/share/doc/$pkg/copyright", <<"EOF");
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: $pkg
Source: https://github.com/neo1ite/mc3-display

Files: *
Copyright: 2026 $name
License: Artistic or GPL-1+
 This is free software; you can redistribute it and/or modify it under the same terms as the Perl 5
 programming language system itself.
 .
 On Debian systems, the complete text of the Artistic License can be found in
 /usr/share/common-licenses/Artistic, and the GNU General Public License version 1 in
 /usr/share/common-licenses/GPL-1.
EOF

setlocale(LC_TIME, q{C});    # RFC 2822 date in the changelog
my $date = strftime('%a, %d %b %Y %H:%M:%S %z', localtime);
spew("$root/usr/share/doc/$pkg/changelog", <<"EOF");
$pkg ($ver) unstable; urgency=low

  * Release $ver, see CHANGELOG.md.

 -- $name <$mail>  $date
EOF
system('gzip', '-9n', "$root/usr/share/doc/$pkg/changelog") == 0 or die "gzip\n";

my $bytes = 0;
$bytes += -s $_ for grep { -f } map { glob "$root/$_" } qw(usr/bin/* usr/lib/*/*/* usr/lib/*/* etc/*/* usr/share/*/*/*);
spew("$root/DEBIAN/control", <<"EOF");
Package: $pkg
Version: $ver
Architecture: all
Maintainer: $name <$mail>
Installed-Size: @{[ int($bytes / 1024) + 1 ]}
Depends: perl (>= 5.30), udev, systemd
Recommends: dmidecode, libnotify-bin, pipewire-bin | pulseaudio-utils | alsa-utils
Section: utils
Priority: optional
Homepage: https://github.com/neo1ite/mc3-display
Description: RAM temperature on the Thermalright MC-3 Digital cooler display
 Shows the hottest DDR5 module temperature (spd5118 sensors) on the
 7-segment display of the Thermalright MC-3 Digital memory cooler
 (USB HID 0416:8001), green, orange or red by thresholds; optionally used
 memory (GB) and memory speed (MT/s), alone or in a loop. Includes a udev
 rule for access without root and a hardened systemd service that starts
 as soon as the cooler appears (at boot or on plug-in), without user login.
 Overheat: red, then a blinking display with beeps and a siren through the
 motherboard PC speaker; desktop notifications and fallback sound in the
 user session (mc3-display-alarm).
EOF
spew("$root/DEBIAN/conffiles", "/etc/default/mc3-display\n");

spew("$root/DEBIAN/postinst", <<'EOF', 0755);
#!/bin/sh
set -e
if [ "$1" = configure ]; then
	# пищалка платы - для сигналов о перегреве (Ubuntu запрещает только её автозагрузку; при загрузке её грузит modules-load.d)
	modprobe pcspkr 2>/dev/null || true
	if command -v udevadm >/dev/null 2>&1; then
		udevadm control --reload-rules || true
	fi
	# правило с тем же именем в /etc полностью перекрывает пакетное - тогда не будет ни доступа к пищалке, ни запуска при
	# подключении кулера
	if [ -e /etc/udev/rules.d/60-thermalright-mc3.rules ]; then
		echo "mc3-display: ВНИМАНИЕ: /etc/udev/rules.d/60-thermalright-mc3.rules перекрывает правило пакета - удалите его:"
		echo "  sudo rm /etc/udev/rules.d/60-thermalright-mc3.rules && sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=input --subsystem-match=hidraw && sudo systemctl restart mc3-display"
	fi
	if [ -d /run/systemd/system ]; then
		systemctl daemon-reload || true
		deb-systemd-helper enable mc3-display.service >/dev/null || true
		# the cooler is already connected - start now (otherwise the service starts when it appears or at boot)
		deb-systemd-invoke restart mc3-display.service >/dev/null || true
		# уведомления и резервный звук в сеансе пользователя - включить для всех пользователей (запустится при входе)
		deb-systemd-helper --user enable mc3-display-alarm.service >/dev/null || true
	fi
	echo "mc3-display: service enabled and started (systemctl status mc3-display); options - /etc/default/mc3-display"
	echo "mc3-display: if another process drove the display before (a script or your own service) - stop it: one device"
fi
exit 0
EOF

spew("$root/DEBIAN/prerm", <<'EOF', 0755);
#!/bin/sh
set -e
if [ -d /run/systemd/system ] && [ "$1" = remove ]; then
	deb-systemd-invoke stop mc3-display.service >/dev/null || true
fi
exit 0
EOF

spew("$root/DEBIAN/postrm", <<'EOF', 0755);
#!/bin/sh
set -e
if [ -d /run/systemd/system ]; then
	systemctl daemon-reload >/dev/null || true
fi
if [ "$1" = purge ] && command -v deb-systemd-helper >/dev/null 2>&1; then
	deb-systemd-helper purge mc3-display.service >/dev/null || true
	deb-systemd-helper --user purge mc3-display-alarm.service >/dev/null || true
fi
if [ "$1" = remove ] || [ "$1" = purge ]; then
	command -v udevadm >/dev/null 2>&1 && udevadm control --reload-rules || true
fi
exit 0
EOF

my $deb = "$opt{out}/$pkg\_$ver\_all.deb";
system('dpkg-deb', '--root-owner-group', '-Zxz', '--build', $root, $deb) == 0 or die "build-deb.pl: dpkg-deb failed\n";
remove_tree($root);
printf "%9.6f  built %s (%d bytes)\n", time - $t0, $deb, -s $deb;

if ($opt{lintian} && system('command -v lintian >/dev/null 2>&1') == 0) {
	my $t = time;
	my @l = `lintian --tag-display-limit 0 $deb 2>&1`;
	printf "%9.6f  lintian: %s\n", time - $t, @l ? scalar(@l) . ' remarks' : 'no remarks';
	print map { "    $_" } @l;
}
print "Install: sudo apt install $deb\n";

sub spew {
	my ($f, $text, $mode) = @_;
	open my $h, '>', $f or die "$f: $!\n";
	print $h $text;
	close $h;
	chmod($mode // 0644, $f);
}

__END__

=encoding utf8

=head1 NAME

build-deb.pl - build the mc3-display Debian package from this repository

=head1 SYNOPSIS

perl build-deb.pl [--out DIR] [--no-lintian]

=head1 DESCRIPTION

Builds dist/mc3-display_VERSION_all.deb: /usr/bin/mc3-display, the udev rule, the hardened system service,
/etc/default/mc3-display (a conffile), man mc3-display(1) from the script's POD, copyright and changelog. The version is
the script's $VERSION. Then checks the package with lintian.

=head1 OPTIONS

=over

=item B<--out> DIR - where to put the package (default: dist/ next to this script).

=item B<--no-lintian> - skip the lintian check.

=item B<-h>, B<--help>; B<--usage>; B<-V>, B<--version>.

=back

=head1 EXIT STATUS

0 - built; 2 - bad option; otherwise - build error (message on stderr).

=head1 LICENSE

This is free software; you can redistribute it and/or modify it under the same terms as the Perl 5 programming
language system itself.

=cut
