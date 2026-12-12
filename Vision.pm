package PDL::ML::Vision::OpenCV;

use strict;
use warnings;
use Carp qw(croak);
use Exporter 'import';
use PDL::LiteF;
use PDL::OpenCV::Imgcodecs ();
use PDL::OpenCV::Imgproc ();

our $VERSION = '0.001';

our @EXPORT_OK = qw(
    imread
    imwrite
    resize
    cvt_color
    normalize
    compose
);

my %INTERP = (
    nearest  => PDL::OpenCV::Imgproc::INTER_NEAREST(),
    linear   => PDL::OpenCV::Imgproc::INTER_LINEAR(),
    cubic    => PDL::OpenCV::Imgproc::INTER_CUBIC(),
    area     => PDL::OpenCV::Imgproc::INTER_AREA(),
    lanczos4 => PDL::OpenCV::Imgproc::INTER_LANCZOS4(),
);

sub imread {
    my ($path, $flags) = @_;
    croak 'imread requires an existing file path'
        unless defined $path && -f $path;
    $flags //= PDL::OpenCV::Imgcodecs::IMREAD_COLOR();
    return PDL::OpenCV::Imgcodecs::imread($path, $flags);
}

sub imwrite {
    my ($path, $img) = @_;
    croak 'imwrite requires a file path and CWH ndarray'
        unless defined $path && ref($img) && eval { $img->isa('PDL') };
    return PDL::OpenCV::Imgcodecs::imwrite($path, $img);
}

sub resize {
    my ($img, $out_w, $out_h, %opts) = @_;
    croak 'resize requires a 3D CWH ndarray'
        unless ref($img) && eval { $img->isa('PDL') } && $img->ndims == 3;
    croak 'out_w and out_h must be positive integers'
        unless defined $out_w && defined $out_h && $out_w > 0 && $out_h > 0;
    my $mode = lc($opts{interpolation} // 'linear');
    my $code = $INTERP{$mode} // croak "Unknown interpolation '$mode'";
    return PDL::OpenCV::Imgproc::resize($img, [$out_w, $out_h], 0, 0, $code);
}

sub cvt_color {
    my ($img, $code) = @_;
    croak 'cvt_color requires a CWH ndarray and color conversion code'
        unless ref($img) && eval { $img->isa('PDL') } && defined $code;
    return PDL::OpenCV::Imgproc::cvtColor($img, $code);
}

sub normalize {
    my ($img, $mean, $std) = @_;
    croak 'normalize requires a 3D CWH ndarray'
        unless ref($img) && eval { $img->isa('PDL') } && $img->ndims == 3;
    croak 'mean and std are required'
        unless defined $mean && defined $std;
    my $m = PDL->topdl(float, $mean);
    my $s = PDL->topdl(float, $std);
    return ($img->float - $m) / $s;
}

sub compose {
    my (@fns) = @_;
    return sub {
        my ($x) = @_;
        for my $fn (@fns) {
            $x = $fn->($x);
        }
        return $x;
    };
}

1;

__END__

=head1 NAME

PDL::ML::Vision::OpenCV - OpenCV backend driver for PDL::ML::Vision

=head1 SYNOPSIS

  use PDL::ML::Vision;
  use PDL::ML::Vision::OpenCV qw(imread resize normalize compose);

  my $img = imread('photo.png');  # CWH layout
  my $out = compose(
      sub { resize($_[0], 224, 224) },
      sub { normalize($_[0], [0.485, 0.456, 0.406], [0.229, 0.224, 0.225]) },
  )->($img);

=head1 DESCRIPTION

Implements the C<opencv> backend driver for L<PDL::ML::Vision> directly inside
L<PDL::OpenCV>, operating rigidly on C<CWH> ndarrays.

=cut
