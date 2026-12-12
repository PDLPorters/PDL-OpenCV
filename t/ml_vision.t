use strict;
use warnings;
use Test::More;
use PDL::LiteF;
use PDL::ML::Vision::OpenCV qw(imread resize cvt_color normalize compose);

my $img = imread('t/qrcode.png');
ok(ref($img) && $img->isa('PDL'), 'imread returns a PDL ndarray');
is($img->ndims, 3, 'imread returns 3D CWH ndarray');

my $resized = resize($img, 64, 48);
is_deeply([$resized->dims], [$img->dim(0), 64, 48], 'resize produces expected CWH dims');

my $norm = normalize($resized, [0.485, 0.456, 0.406], [0.229, 0.224, 0.225]);
is_deeply([$norm->dims], [$img->dim(0), 64, 48], 'normalize preserves CWH dims');

my $pipe = compose(
    sub { resize($_[0], 32, 32) },
    sub { normalize($_[0], [0.5, 0.5, 0.5], [0.5, 0.5, 0.5]) },
);
my $out = $pipe->($img);
is_deeply([$out->dims], [$img->dim(0), 32, 32], 'compose runs resize + normalize');

done_testing;
