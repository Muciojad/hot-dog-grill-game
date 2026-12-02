import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../art/nine_slice.dart';

/// Which box side the slice image is fitted to; it sets the border scale.
enum NineSliceFit { height, width }

/// [child] on a [NineSlice] background whose borders keep their shape.
class NineSliceBox extends StatefulWidget {
  const NineSliceBox({
    required this.slice,
    this.fit = NineSliceFit.height,
    this.padding = EdgeInsets.zero,
    this.child,
    super.key,
  });

  final NineSlice slice;
  final NineSliceFit fit;
  final EdgeInsetsGeometry padding;
  final Widget? child;

  @override
  State<NineSliceBox> createState() => _NineSliceBoxState();
}

class _NineSliceBoxState extends State<NineSliceBox> {
  ImageStream? _stream;
  ImageInfo? _info;
  late final ImageStreamListener _listener = ImageStreamListener(_onImage);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(NineSliceBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slice.asset != widget.slice.asset) _resolve();
  }

  void _resolve() {
    final stream = AssetImage(widget.slice.assetPath)
        .resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  void _onImage(ImageInfo info, bool synchronousCall) {
    setState(() {
      _info?.dispose();
      _info = info;
    });
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _NineSlicePainter(_info?.image, widget.slice, widget.fit),
      child: Padding(padding: widget.padding, child: widget.child),
    );
  }
}

class _NineSlicePainter extends CustomPainter {
  _NineSlicePainter(this._image, this._slice, this._fit);

  final ui.Image? _image;
  final NineSlice _slice;
  final NineSliceFit _fit;

  @override
  void paint(Canvas canvas, Size size) {
    final image = _image;
    if (image == null) return;
    final borderScale = switch (_fit) {
      NineSliceFit.height => size.height / _slice.height,
      NineSliceFit.width => size.width / _slice.width,
    };
    paintNineSlice(
      canvas,
      image,
      _slice,
      Offset.zero & size,
      borderScale: borderScale,
      paint: Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_NineSlicePainter oldDelegate) =>
      oldDelegate._image != _image ||
      oldDelegate._slice != _slice ||
      oldDelegate._fit != _fit;
}
