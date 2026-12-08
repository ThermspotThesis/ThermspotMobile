import 'dart:async';
//
// void main() async {
//   final controller = StreamController<int>();
//
//   final subscription = controller.stream.listen((charge) {
//     print('Battery charge: $charge%');
//   });
//
//   controller.add(100);
//   controller.add(90);
//   controller.add(80);
//
//   await controller.close();
//   await subscription.cancel();
// }

// void main() async{
//   final controller = StreamController<double>();
//
//   final subscription = controller.stream.listen(( temperature) {
//     print('Temperature: $temperature°C');
//   });
//
//   controller.add(100.0);
//   controller.add(150.0);
//   controller.add(200.0);
// }

import 'dart:async';

void main() async {
  final controller = StreamController<double>.broadcast();

  // TODO: Create a Monitor subscription.
  final monitorSubscription = controller.stream.listen((temperature){
    print('Monitor temperature: $temperature°C');
  });

  // TODO: Create a Heatmap subscription.
  final heatmapSubscription = controller.stream.listen((temperature){
    print('Heatmap temperature: $temperature°C');
  });

  // TODO: Publish temperatures.
  controller.add(100.0);

  await Future.delayed(
    const Duration(microseconds: 100)
  );

  await monitorSubscription.cancel();
  
  controller.add(150.0);
  controller.add(200.0);

  // TODO: Close the controller.
  controller.close();
}