use strict;
use warnings;
use Test::More;

use PDL::LiteF;
use PDL::NiceSlice;
use PDL::OpenCV;
use PDL::OpenCV::Imgproc;
use PDL::OpenCV::Imgcodecs;
use PDL::OpenCV::Objdetect;
use Alien::OpenCV;
use File::Spec;

my @share_dirs = ();
my $alien_share_dir;
$alien_share_dir = Alien::OpenCV->share_dir if Alien::OpenCV->can('share_dir');
push @share_dirs, $alien_share_dir if defined $alien_share_dir and -e $alien_share_dir;
unless (@share_dirs) {
    my @includes = grep { /[\\\/]include[\\\/]opencv4/ } split/-I/, Alien::OpenCV->cflags;
    foreach my $inc (@includes) {
        my @dirs = File::Spec->splitdir($inc);
        pop @dirs;#remove opencv4
        pop @dirs;#remove include
        ## these variants are relative to the include folder's parent
        my @subdirs = (
            ['share', 'opencv4'], #linux, macos homebrew
            ['share', 'data'], #possible variant
            ['libexec', 'opencv4', 'share', 'data'], #macos macports
        );
        foreach my $sdir (@subdirs) {
            next unless (ref $sdir eq 'ARRAY' and scalar(@$sdir));
            my $share_dir = File::Spec->catdir(@dirs, @$sdir);
            push @share_dirs, $share_dir if -e $share_dir;
        }
    }
}
my $haarcascade_frontalface_alt;
foreach my $share_dir (@share_dirs) {
    my $xml_file = File::Spec->catfile($share_dir, 'haarcascades', 'haarcascade_frontalface_alt.xml');
    if (-e $share_dir and -e $xml_file) {
        $haarcascade_frontalface_alt = $xml_file;
        note "Found haarcascade_frontalface_alt.xml in $share_dir as $xml_file";
        last;
    }
}

my $lena = 't/lena.jpg';
SKIP: {
    skip "Cannot find haarcascade_frontalface_alt.xml" unless (defined $haarcascade_frontalface_alt and -e $haarcascade_frontalface_alt);
    skip "Cannot find $lena" unless (defined $lena and -e $lena);
    my $img = PDL::OpenCV::Imgcodecs::imread($lena);
    isa_ok $img, 'PDL', "$lena was loaded as a PDL";
    ## even though we load PDL::OpenCV::Objdetect, the CascadeClassifier is in PDL::OpenCV
    my $face_cascade = PDL::OpenCV::CascadeClassifier->new2($haarcascade_frontalface_alt);
    isa_ok $face_cascade, 'PDL::OpenCV::CascadeClassifier', "$haarcascade_frontalface_alt was loaded";

    my $gray = PDL::OpenCV::Imgproc::cvtColor($img, PDL::OpenCV::Imgproc::COLOR_BGR2GRAY);
    my $faces = $face_cascade->detectMultiScale($gray);
    isa_ok $faces, 'PDL', 'We detected some possible faces';
    is $faces->getdim(1), 1, 'We detected 1 face';
    is $faces->getdim(0), 4, 'We detected face coordinates';
    note $faces->(,0:0);
    my $rect_top = $faces->(,0:0)->(0:1);
    my $rect_size = $faces->(,0:0)->(2:3);
    my $rect_bottom = $rect_top + $rect_size;
    isa_ok $rect_top, 'PDL';
    isa_ok $rect_size, 'PDL';
    is_deeply [$rect_top->dims], [2, 1], "Top of face rectangle is at $rect_top";
    is_deeply [$rect_bottom->dims], [2, 1], "Bottom of face rectangle is at $rect_bottom";
    is_deeply [$rect_size->dims], [2, 1], "size of face rectangle is $rect_size";
}
done_testing();

