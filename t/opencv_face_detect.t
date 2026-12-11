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

my $sep = ($^O =~ /win32/) ? '\\' : '/';
my @includes = grep { /${sep}include${sep}opencv4/ } split/-I/, Alien::OpenCV->cflags;
my $haarcascade_frontalface_alt;

foreach my $inc (@includes) {
    my $prefix = $1 if $inc =~ /^(.*)${sep}include${sep}opencv4/;
    next unless defined $prefix;
    $haarcascade_frontalface_alt = join($sep, $prefix, qw(share opencv4 haarcascades haarcascade_frontalface_alt.xml));
    last if -e $haarcascade_frontalface_alt;
}
my $lena = 't/lena.jpg';
SKIP: {
    skip "Cannot find $haarcascade_frontalface_alt" unless -e $haarcascade_frontalface_alt;
    skip "Cannot find $lena" unless -e $lena;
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

