import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';


import 'package:hive_flutter/hive_flutter.dart';
import 'models/blocked_number.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  await Hive.initFlutter();

  Hive.registerAdapter(
    BlockedNumberAdapter(),
  );

  await Hive.openBox<BlockedNumber>(
    'blocked_numbers',
  );

  runApp(const PeaceLockApp());
}
List<String> temporaryBlockedNumbers = [];
final blockedBox =
Hive.box<BlockedNumber>(
  'blocked_numbers',
);

class PeaceLockApp extends StatelessWidget {
  const PeaceLockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Peace Lock',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const HomeScreen(),
    );
  }
}


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() =>
      _HomeScreenState();
}




class _HomeScreenState extends State<HomeScreen> {

final TextEditingController numberController =
TextEditingController();

static const platform =
MethodChannel('peace_lock/channel');
final FirebaseAuth _auth =
    FirebaseAuth.instance;

final GoogleSignIn _googleSignIn =
GoogleSignIn();
final FirebaseFirestore firestore =
    FirebaseFirestore.instance;
Future<void> uploadBlockedNumbersToCloud() async {

  final user =
      FirebaseAuth.instance.currentUser;

  if (user == null) {
    return;
  }

  final numbers =
  blockedBox.values
      .map((e) => e.number)
      .toList();

  await firestore
      .collection('users')
      .doc(user.uid)
      .set({
    'blocked_numbers': numbers,
  });

  debugPrint(
    "BLOCKED NUMBERS UPLOADED",
  );
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Cloud Backup Success',
      ),
    ),
  );
}
Future<void> restoreBlockedNumbersFromCloud() async {

  final user =
      FirebaseAuth.instance.currentUser;

  if (user == null) {
    return;
  }

  final doc =
  await firestore
      .collection('users')
      .doc(user.uid)
      .get();

  debugPrint(
    "RESTORE DOCUMENT FOUND = ${doc.exists}",
  );
  if (doc.exists) {

    final data = doc.data();

    final numbers =
    List<String>.from(
      data?['blocked_numbers'] ?? [],
    );

    debugPrint(
      "RESTORED NUMBERS = $numbers",
    );
    for (String number in numbers) {

      bool exists =
      blockedBox.values.any(
            (item) =>
        item.number == number,
      );

      if (!exists) {

        blockedBox.add(
          BlockedNumber(
            number: number,
            isPermanent: true,
            blockedDate: DateTime.now(),
            expiryDate: null,
          ),
        );
      }
    }
    await syncBlockedNumbersToAndroid();

    debugPrint(
      "ANDROID SYNC AFTER RESTORE",
    );
  }
}
Future<void> signInWithGoogle() async {
  debugPrint("LOGIN BUTTON PRESSED");
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Login Started'),
    ),
  );
  try {
    final GoogleSignInAccount? googleUser =
    await _googleSignIn.signIn();

    if (googleUser == null) {
      return;
    }

    final GoogleSignInAuthentication
    googleAuth =
    await googleUser.authentication;

    final credential =
    GoogleAuthProvider.credential(
      accessToken:
      googleAuth.accessToken,
      idToken:
      googleAuth.idToken,
    );

    final userCredential =
    await _auth.signInWithCredential(
      credential,
    );

    debugPrint(
      "LOGIN SUCCESS: ${userCredential.user?.email}",
    );
    final user = FirebaseAuth.instance.currentUser;

    debugPrint(
      "USER EMAIL: ${user?.email}",
    );

    debugPrint(
      "USER UID: ${user?.uid}",
    );
    
    await restoreBlockedNumbersFromCloud();

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text(
          'Google Login Success',
        ),
      ),
    );
  } catch (e) {
    debugPrint(
      'Google Sign In Error: $e',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'ERROR: $e',
        ),
      ),
    );
  }
}


Future<void> syncBlockedNumbersToAndroid() async {
  try {
    final numbers = blockedBox.values
        .map((e) => e.number)
        .toList();

    debugPrint(
      "SYNC NUMBERS = $numbers",
    );

    await platform.invokeMethod(
      'saveBlockedNumbers',
      {
        'numbers': numbers,
      },
    );
  } catch (e) {
    debugPrint(
      'Google Sign In Error: $e',
    );
  }
}
  void checkExpiredNumbers() {
    final keysToDelete = [];

    for (int i = 0; i < blockedBox.length; i++) {
      final item = blockedBox.getAt(i);
      if (item != null &&
          !item.isPermanent &&
          item.expiryDate != null &&
          item.expiryDate!.isBefore(
            DateTime.now(),
          )) {
        keysToDelete.add(
          blockedBox.keyAt(i),
        );
      }
    }

    for (var key in keysToDelete) {
      blockedBox.delete(key);
    }
  }

  @override
  void initState() {
    super.initState();

    checkExpiredNumbers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Block Number'),

        actions: [

          PopupMenuButton<String>(
            itemBuilder: (context) =>
            [

              const PopupMenuItem(
                value: 'Temporary Block List',
                child:
                Text('Temporary Block List'),
              ),

              const PopupMenuItem(
                value: 'Settings',
                child: Text('Settings'),
              ),
            ],

            onSelected: (value) {
              if (value ==
                  'Temporary Block List') {
                showTemporaryBlockList();
              }
            },
          ),
        ],
      ),

      body: Padding(
        padding:
        const EdgeInsets.symmetric(
          horizontal: 16,
        ),

        child: Column(
          children: [

            const SizedBox(height: 30),

            TextField(
              controller: numberController,

              keyboardType:
              TextInputType.phone,

              decoration: InputDecoration(
                hintText:
                'Enter phone number',

                border: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(
                      12),
                ),
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              height: 55,

              child: ElevatedButton(
                onPressed: () {
                  if (numberController.text.isNotEmpty) {
                    String enteredNumber =
                    numberController.text
                        .replaceAll(
                      RegExp(r'[^0-9]'),
                      '',
                    );

                    if (enteredNumber.length > 10) {
                      enteredNumber =
                          enteredNumber.substring(
                            enteredNumber.length - 10,
                          );
                    }

                    bool alreadyBlocked =
                    blockedBox.values.any(
                          (item) {
                        String savedNumber =
                        item.number.replaceAll(
                          RegExp(r'[^0-9]'),
                          '',
                        );

                        if (savedNumber.length > 10) {
                          savedNumber =
                              savedNumber.substring(
                                savedNumber.length - 10,
                              );
                        }

                        return savedNumber ==
                            enteredNumber;
                      },
                    );

                    if (alreadyBlocked) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Number already blocked',
                          ),
                        ),
                      );
                    } else {
                      showBlockTypeDialog(
                        numberController.text,
                      );
                    }
                  }
                },

                child: const Text(
                  '+ Add Number',

                  style: TextStyle(
                    fontSize: 18,
                  ),
                ),
              ),
            ),


            const Spacer(),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: signInWithGoogle,
                child: const Text(
                  'Login with Google',
                ),
              ),
            ),

            const SizedBox(height: 20),


          ],
        ),
      ),
    );
  }

  void showBlockTypeDialog(String number) {
    showDialog(
      context: context,

      builder: (context) {
        return AlertDialog(
          title:
          const Text('Choose Block Type'),

          content: Column(
            mainAxisSize:
            MainAxisSize.min,

            children: [

              ListTile(
                leading: const Icon(
                  Icons.timer,
                ),

                title:
                const Text(
                    'Temporary Block'),

                onTap: () {
                  Navigator.pop(context);

                  showDurationDialog(number);
                },
              ),

              ListTile(
                leading: const Icon(
                  Icons.lock,
                  color: Colors.red,
                ),

                title:
                const Text(
                    'Permanent Block'),

                onTap: () {
                  Navigator.pop(context);

                  firstPermanentDialog(
                      number);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void showDurationDialog(String number) {
    final TextEditingController
    durationController =
    TextEditingController();

    showDialog(
      context: context,

      builder: (context) {
        return AlertDialog(
          title:
          const Text('Select Duration'),

          content: Column(
            mainAxisSize:
            MainAxisSize.min,

            children: [

              ListTile(
                title:
                const Text('Days'),

                onTap: () {
                  Navigator.pop(context);

                  showCountDialog(
                    number,
                    'Days',
                    durationController,
                  );
                },
              ),

              ListTile(
                title:
                const Text('Months'),

                onTap: () {
                  Navigator.pop(context);

                  showCountDialog(
                    number,
                    'Months',
                    durationController,
                  );
                },
              ),

              ListTile(
                title:
                const Text('Years'),

                onTap: () {
                  Navigator.pop(context);

                  showCountDialog(
                    number,
                    'Years',
                    durationController,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void showCountDialog(String number,
      String type,
      TextEditingController
      durationController) {
    showDialog(
      context: context,

      builder: (context) {
        return AlertDialog(
          title:
          Text('Enter $type'),

          content: TextField(
            controller:
            durationController,

            keyboardType:
            TextInputType.number,

            decoration:
            InputDecoration(
              hintText:
              'How many $type?',
            ),
          ),

          actions: [

            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },

              child:
              const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                if (durationController
                    .text
                    .isNotEmpty) {
                  setState(() {
                    temporaryBlockedNumbers.add(
                      '$number '
                          '(${durationController.text} $type)',
                    );
                    DateTime expiryDate = DateTime.now();

                    int value = int.parse(
                      durationController.text,
                    );

                    if (type == 'Days') {
                      expiryDate = expiryDate.add(
                        Duration(days: value),
                      );
                    } else if (type == 'Months') {
                      expiryDate = expiryDate.add(
                        Duration(days: value * 30),
                      );
                    } else if (type == 'Years') {
                      expiryDate = expiryDate.add(
                        Duration(days: value * 365),
                      );
                    }

                    blockedBox.add(
                      BlockedNumber(
                        number: number,
                        isPermanent: false,
                        blockedDate: DateTime.now(),
                        expiryDate: expiryDate,
                      ),
                    );

                    syncBlockedNumbersToAndroid();
                    uploadBlockedNumbersToCloud();

                  });

                  Navigator.pop(context);

                  numberController.clear();
                }
              },

              child:
              const Text('Block'),
            ),
          ],
        );
      },
    );
  }

  void firstPermanentDialog(String number) {
    showDialog(
      context: context,

      builder: (context) {
        return AlertDialog(
          title:
          const Text('Permanent Block'),

          content: const Text(
            'This number will be permanently hidden.\n\nContinue?',
          ),

          actions: [

            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },

              child:
              const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);

                secondPermanentDialog(
                    number);
              },

              child:
              const Text('Continue'),
            ),
          ],
        );
      },
    );
  }

  void secondPermanentDialog(String number) {
    showDialog(
      context: context,

      builder: (context) {
        return AlertDialog(
          title:
          const Text('Final Confirmation'),

          content: const Text(
            'You cannot revert this action.\n\nDo you want to permanently block this number?',
          ),

          actions: [

            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },

              child:
              const Text('No'),
            ),

            ElevatedButton(
              style:
              ElevatedButton.styleFrom(
                backgroundColor:
                Colors.red,
              ),

              onPressed: () {
                blockedBox.add(
                  BlockedNumber(
                    number: number,
                    isPermanent: true,
                    blockedDate: DateTime.now(),
                    expiryDate: null,
                  ),
                );


                syncBlockedNumbersToAndroid();

                uploadBlockedNumbersToCloud();

                Navigator.pop(context);

                numberController.clear();



                numberController.clear();

                ScaffoldMessenger.of(context)
                    .showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Number Permanently Blocked',
                    ),
                  ),
                );
              },

              child: const Text(
                'Block Forever',

                style: TextStyle(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void showTemporaryBlockList() {
    final temporaryNumbers =
    blockedBox.values
        .where(
          (item) => !item.isPermanent,
    )
        .toList();

    showDialog(
      context: context,

      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Temporary Block List',
          ),

          content: SizedBox(
            width: double.maxFinite,

            child: temporaryNumbers.isEmpty

                ? const Center(
              child: Text(
                'No blocked numbers',
              ),
            )

                : ListView.builder(
              shrinkWrap: true,

              itemCount:
              temporaryNumbers.length,

              itemBuilder:
                  (context, index) {
                final blockedNumber =
                temporaryNumbers[index];

                return ListTile(
                  leading: const Icon(
                    Icons.block,
                    color: Colors.red,
                  ),

                  title: Text(
                    blockedNumber.number,
                  ),
                );
              },
            ),
          ),

          actions: [

            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },

              child: const Text(
                'Close',
              ),
            ),
          ],
        );
      },
    );
  }
}