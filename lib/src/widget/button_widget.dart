part of '../pending_button.dart';

class _ButtonWidget extends StatefulWidget {
  final Function? onError;
  final Function? onSuccess;
  final Function? beforeFunction;
  final Function asynFunction;
  final double? height;
  final double? width;
  final double borderRadius;
  final Color foregroundColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color succesColor;
  final Color errorColor;
  final ButtonType buttonType;
  final Duration animationDuration;
  final Color onCheckColor;
  final TextStyle mediumTheme;
  final PendingButtonController? autoRun;
  final Widget child;

  const _ButtonWidget({
    required this.asynFunction,
    required this.onError,
    required this.onSuccess,
    required this.beforeFunction,
    required this.height,
    required this.width,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.borderRadius,
    required this.buttonType,
    required this.succesColor,
    required this.errorColor,
    required this.animationDuration,
    required this.onCheckColor,
    required this.mediumTheme,
    required this.autoRun,
    required this.child,
  });

  @override
  State<_ButtonWidget> createState() => _ButtonWidgetState();
}

class _ButtonWidgetState extends State<_ButtonWidget> {
  //How long the success or error state is displayed
  static const _resultDuration = Duration(seconds: 1);

  ButtonState _buttonState = ButtonState.idle;

  //True from the tap until the action ends, including beforeFunction
  bool _isRunning = false;

  Timer? _resetTimer;

  @override
  void initState() {
    super.initState();
    widget.autoRun?._attach(_onPressed);
  }

  @override
  void didUpdateWidget(covariant _ButtonWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoRun != widget.autoRun) {
      oldWidget.autoRun?._detach(_onPressed);
      widget.autoRun?._attach(_onPressed);
    }
  }

  @override
  void dispose() {
    _resetTimer?.cancel();
    widget.autoRun?._detach(_onPressed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _ButtonAnimated(
      backgroundColor: widget.backgroundColor,
      borderColor: widget.borderColor,
      buttonState: _buttonState,
      foregroundColor: widget.foregroundColor,
      height: widget.height,
      borderRadius: widget.borderRadius,
      width: widget.width,
      buttonType: widget.buttonType,
      succesColor: widget.succesColor,
      errorColor: widget.errorColor,
      animationDuration: widget.animationDuration,
      onCheckColor: widget.onCheckColor,
      mediumTheme: widget.mediumTheme,
      onPressed: _onPressed,
      child: widget.child,
    );
  }

  //Single entry point for the taps and the controller
  Future<void> _onPressed() async {
    if (_isRunning || _buttonState != ButtonState.idle) return;
    _isRunning = true;
    try {
      if (widget.beforeFunction != null) {
        final beforeResult = await widget.beforeFunction!();
        if (!mounted || !beforeResult) return;
      }
      await _runAction();
    } finally {
      _isRunning = false;
    }
  }

  Future<void> _runAction() async {
    //Only the errors of asynFunction are sent to onError, so the callbacks
    //are called outside of the try blocks
    final dynamic response;
    try {
      response = widget.asynFunction();
    } catch (error) {
      widget.onError?.call(error);
      return;
    }

    //Check the returned value and not the function type: a function declared
    //as dynamic can also return a Future
    if (response is! Future) {
      widget.onSuccess?.call(response);
      return;
    }

    setState(() => _buttonState = ButtonState.loading);
    final dynamic result;
    try {
      result = await response;
    } catch (error) {
      if (!mounted) return;
      _showResult(ButtonState.error);
      widget.onError?.call(error);
      return;
    }
    if (!mounted) return;
    _showResult(ButtonState.success);
    widget.onSuccess?.call(result);
  }

  //Display the result, then go back to idle
  void _showResult(ButtonState result) {
    setState(() => _buttonState = result);
    _resetTimer = Timer(_resultDuration, () {
      setState(() => _buttonState = ButtonState.idle);
    });
  }
}
