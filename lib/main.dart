import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  runApp(const BubbleLevelApp());
}

class BubbleLevelApp extends StatelessWidget {
  const BubbleLevelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PRECISION BUBBLE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const BubbleLevelScreen(),
    );
  }
}

class BubbleLevelScreen extends StatefulWidget {
  const BubbleLevelScreen({super.key});

  @override
  State<BubbleLevelScreen> createState() => _BubbleLevelScreenState();
}

class _BubbleLevelScreenState extends State<BubbleLevelScreen>
    with TickerProviderStateMixin {

  AccelerometerEvent? _accelerometerEvent;
  late StreamSubscription<AccelerometerEvent> _accelerometerSubscription;

  late AnimationController _bubbleController;
  late AnimationController _completeController;
  late Animation<double> _bubbleScaleAnimation;

  // === CALIBRACIÓN ===
  double _offsetX = 0.0;
  double _offsetY = 0.0;
  bool _isCalibrated = false;

  // === FILTRO DE SUAVIZADO ===
  double _smoothedX = 0.0;
  double _smoothedY = 0.0;
  static const double _filterAlpha = 0.15; // Factor de suavizado (0.1-0.2 es óptimo)

  bool _isLevel = false;
  double _precision = 0.0;
  int _levelFrameCounter = 0; // Contador para confirmar estabilidad

  @override
  void initState() {
    super.initState();

    _bubbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _bubbleScaleAnimation = Tween<double>(begin: 1.0, end: 1.4).animate(
      CurvedAnimation(parent: _bubbleController, curve: Curves.elasticOut),
    );

    _completeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _accelerometerSubscription = accelerometerEvents.listen((event) {
      setState(() {
        _accelerometerEvent = event;
      });

      // Aplicar calibración
      double calibratedX = event.x - _offsetX;
      double calibratedY = event.y - _offsetY;

      // === APLICAR FILTRO LOW-PASS ===
      _smoothedX = (_filterAlpha * calibratedX) + ((1 - _filterAlpha) * _smoothedX);
      _smoothedY = (_filterAlpha * calibratedY) + ((1 - _filterAlpha) * _smoothedY);

      final double absX = _smoothedX.abs();
      final double absY = _smoothedY.abs();

      // Precisión suave (ahora más tolerante)
      _precision = (100 - (absX + absY) * 15).clamp(0.0, 100.0);

      // Nivelado: umbral reducido (0.5 en lugar de 0.7)
      final bool isFlat = absX < 0.5 && absY < 0.5;

      if (isFlat) {
        _levelFrameCounter++;
        // Requiere 8 frames consecutivos de estabilidad (~80ms a 100fps)
        if (_levelFrameCounter > 8 && !_isLevel) {
          _isLevel = true;
          _bubbleController.forward().then((_) => _bubbleController.reverse());
          _completeController.forward().then((_) => _completeController.reverse());
        }
      } else {
        _levelFrameCounter = 0;
        _isLevel = false;
      }
    });
  }

  void _calibrate() {
    if (_accelerometerEvent != null) {
      setState(() {
        _offsetX = _accelerometerEvent!.x;
        _offsetY = _accelerometerEvent!.y;
        _smoothedX = 0.0;
        _smoothedY = 0.0;
        _isCalibrated = true;
        _precision = 100.0;
        _isLevel = true;
        _levelFrameCounter = 0;
      });

      // Animación de calibración
      _bubbleController.forward().then((_) => _bubbleController.reverse());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Calibrado correctamente'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  void dispose() {
    _accelerometerSubscription.cancel();
    _bubbleController.dispose();
    _completeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double bubbleX = 0;
    double bubbleY = 0;

    if (_accelerometerEvent != null) {
      // Usar valores suavizados para el movimiento
      // X: izquierda/derecha, Y: arriba/abajo
      bubbleX = (_smoothedX * 8.5).clamp(-110.0, 110.0);
      bubbleY = (_smoothedY * -8.5).clamp(-110.0, 110.0);
    }

    final bool isLevel = _precision >= 95;

    return Scaffold(
      backgroundColor: const Color(0xFF0A001F),
      appBar: AppBar(
        title: const Text(
          'PRECISION BUBBLE',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 3),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Calibrar',
            onPressed: _calibrate,
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Título de calibración
            if (_isCalibrated)
              const Text(
                'CALIBRADO',
                style: TextStyle(color: Colors.greenAccent, fontSize: 16, letterSpacing: 2),
              ),

            const SizedBox(height: 10),

            Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isLevel ? Colors.greenAccent : Colors.purpleAccent,
                  width: 14,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isLevel
                        ? Colors.greenAccent.withOpacity(0.7)
                        : Colors.purpleAccent.withOpacity(0.5),
                    blurRadius: 50,
                    spreadRadius: 15,
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(width: 290, height: 290, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isLevel ? Colors.greenAccent.withOpacity(0.5) : Colors.white24, width: 2))),
                  Container(width: 240, height: 240, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isLevel ? Colors.greenAccent.withOpacity(0.4) : Colors.white24, width: 2))),

                  Container(width: 4, height: 260, color: isLevel ? Colors.greenAccent : Colors.white38),
                  Container(width: 260, height: 4, color: isLevel ? Colors.greenAccent : Colors.white38),

                  Transform.translate(
                    offset: Offset(bubbleX, bubbleY),
                    child: AnimatedBuilder(
                      animation: _bubbleController,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: isLevel ? _bubbleScaleAnimation.value : 1.0,
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: isLevel ? [Colors.green[100]!, Colors.greenAccent] : [Colors.white, const Color(0xFFAAAAAA)],
                                center: const Alignment(-0.4, -0.4),
                              ),
                              border: Border.all(color: Colors.black, width: 6),
                              boxShadow: [BoxShadow(color: isLevel ? Colors.greenAccent : Colors.white, blurRadius: 25, spreadRadius: 5)],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('PRECISIÓN', style: TextStyle(fontSize: 18, letterSpacing: 2)),
                      Text('${_precision.toStringAsFixed(0)}%',
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.greenAccent)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: _precision / 100,
                      minHeight: 16,
                      backgroundColor: Colors.white10,
                      valueColor: AlwaysStoppedAnimation(isLevel ? Colors.greenAccent : Colors.purpleAccent),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            if (_accelerometerEvent != null)
              Text(
                'X: ${_smoothedX.toStringAsFixed(3)}   Y: ${_smoothedY.toStringAsFixed(3)}',
                style: const TextStyle(fontSize: 14, color: Colors.white54),
              ),

            const SizedBox(height: 30),

            ElevatedButton.icon(
              onPressed: _calibrate,
              icon: const Icon(Icons.refresh),
              label: const Text('CALIBRAR EN ESTA POSICIÓN'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.greenAccent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),

            const SizedBox(height: 20),

            if (isLevel)
              AnimatedBuilder(
                animation: _completeController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: 0.8 + _completeController.value * 0.3,
                    child: const Text(
                      '✓ LEVEL COMPLETE!',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.greenAccent,
                        letterSpacing: 4,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}