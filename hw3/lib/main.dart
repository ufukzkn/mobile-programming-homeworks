import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const ink = Color(0xff202044);
const violet = Color(0xff5232ae);
const paper = Color(0xfff6f4fc);
const useEmulators = bool.fromEnvironment('FIREBASE_EMULATORS');
const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
const appId = String.fromEnvironment('FIREBASE_APP_ID');
const senderId = String.fromEnvironment('FIREBASE_SENDER_ID');

Future<ChatService> connectFirebase() async {
  final options = useEmulators
      ? FirebaseOptions(
          projectId: 'demo-campus-messenger',
          apiKey: 'demo-key',
          appId: kIsWeb ? '1:123456789:web:demo' : '1:123456789:android:demo',
          messagingSenderId: '123456789',
        )
      : _cloudOptions();
  await Firebase.initializeApp(options: options);
  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;
  if (useEmulators) {
    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';
    await auth.useAuthEmulator(host, 9099);
    db.useFirestoreEmulator(host, 8081);
  }
  return ChatService(auth, db);
}

FirebaseOptions _cloudOptions() {
  if ([projectId, apiKey, appId, senderId].any((value) => value.isEmpty)) {
    throw StateError('Configure Firebase using the project README.');
  }
  return const FirebaseOptions(
    projectId: projectId,
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: senderId,
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final service = connectFirebase();
  runApp(
    MessengerApp(
      home: FutureBuilder<ChatService>(
        future: service,
        builder: (_, snapshot) {
          if (snapshot.hasError) {
            return const Scaffold(
              body: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Firebase is unavailable. Check the project setup in the README.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            );
          }
          final chat = snapshot.data;
          return chat == null
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : JoinScreen(joinRoom: chat.join);
        },
      ),
    ),
  );
}

class ChatService {
  ChatService(this.auth, this.db);

  final FirebaseAuth auth;
  final FirebaseFirestore db;

  Future<ChatRoom> join(String name, String code) async {
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user!;
    final room = db.collection('rooms').doc(code);
    await room.collection('members').doc(user.uid).set({'name': name});
    return ChatRoom(room, user.uid, name);
  }
}

class ChatRoom {
  ChatRoom(this.room, this.uid, this.name);

  final DocumentReference<Map<String, dynamic>> room;
  final String uid;
  final String name;

  Query<Map<String, dynamic>> get latest => room
      .collection('messages')
      .orderBy('sentAt', descending: true)
      .limit(100);

  Future<void> send(String text) => room.collection('messages').add({
    'uid': uid,
    'name': name,
    'text': text,
    'sentAt': FieldValue.serverTimestamp(),
  });
}

class MessengerApp extends StatelessWidget {
  const MessengerApp({super.key, required this.home});
  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Campus Messenger',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: violet, surface: paper),
      scaffoldBackgroundColor: paper,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    home: home,
  );
}

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, required this.joinRoom});
  final Future<ChatRoom> Function(String, String) joinRoom;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _code = TextEditingController();
  bool _joining = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    if (_joining || !_form.currentState!.validate()) return;
    setState(() {
      _joining = true;
      _error = null;
    });
    try {
      final room = await widget
          .joinRoom(_name.text.trim(), _code.text.trim().toUpperCase())
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => ChatScreen(room: room)),
      );
    } on Exception {
      if (mounted) {
        setState(
          () => _error = 'Could not join. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  void _newCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    _code.text = List.generate(
      12,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ListView(
            padding: const EdgeInsets.all(24),
            shrinkWrap: true,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: ink,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/campus_messenger.png',
                        width: 60,
                        height: 60,
                        excludeFromSemantics: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Campus Messenger',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 31,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Generate a room code or enter one shared with you.',
                      style: TextStyle(color: Color(0xffe4dafb)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _name,
                      enabled: !_joining,
                      maxLength: 24,
                      decoration: const InputDecoration(
                        labelText: 'Display name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) {
                        final name = value!.trim();
                        return name.isEmpty || name.length > 24
                            ? 'Enter a display name of up to 24 characters.'
                            : null;
                      },
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _code,
                      enabled: !_joining,
                      maxLength: 12,
                      textCapitalization: TextCapitalization.characters,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: 'Room code',
                        prefixIcon: const Icon(Icons.tag),
                        suffixIcon: IconButton(
                          tooltip: 'Generate room code',
                          onPressed: _joining ? null : _newCode,
                          icon: const Icon(Icons.shuffle_rounded),
                        ),
                      ),
                      validator: (value) =>
                          RegExp(r'^[A-Z0-9]{12}$')
                              .hasMatch(value!.trim().toUpperCase())
                          ? null
                          : 'Use a 12-character room code.',
                      onFieldSubmitted: (_) => _join(),
                    ),
                    if (_error case final error?)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          error,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _joining ? null : _join,
                      icon: _joining
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.arrow_forward_rounded),
                      label: Text(_joining ? 'Joining…' : 'Join room'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.room});
  final ChatRoom room;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _draft = TextEditingController();
  late Stream<QuerySnapshot<Map<String, dynamic>>> _messages;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() =>
      _messages = widget.room.latest.snapshots(includeMetadataChanges: true);

  Future<void> _send() async {
    final text = _draft.text.trim();
    if (_sending || text.isEmpty || text.length > 500) return;
    setState(() => _sending = true);
    try {
      await widget.room.send(text);
      if (mounted && _draft.text.trim() == text) _draft.clear();
    } on FirebaseException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message could not be sent. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        '# ${widget.room.room.id}',
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
      actions: [
        IconButton(
          tooltip: 'Copy room code',
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: widget.room.room.id));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Room code copied.')),
              );
            }
          },
          icon: const Icon(Icons.copy_outlined),
        ),
      ],
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _messages,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: TextButton(
                        onPressed: () => setState(_listen),
                        child: const Text('Could not load messages. Retry'),
                      ),
                    );
                  }
                  final data = snapshot.data;
                  if (data == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (data.docs.isEmpty) {
                    return Center(
                      child: Text(
                        data.metadata.isFromCache
                            ? 'Waiting for a connection…'
                            : 'Say hello to start the conversation.',
                      ),
                    );
                  }
                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: data.docs.length,
                    itemBuilder: (_, index) {
                      final doc = data.docs[index];
                      final message = doc.data();
                      final time = message['sentAt'];
                      return MessageBubble(
                        own: message['uid'] == widget.room.uid,
                        name: message['name'] as String,
                        text: message['text'] as String,
                        time:
                            time is Timestamp && !doc.metadata.hasPendingWrites
                            ? time.toDate()
                            : null,
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _draft,
                        maxLength: 500,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Write a message',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Send message',
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.own,
    required this.name,
    required this.text,
    required this.time,
  });

  final bool own;
  final String name;
  final String text;
  final DateTime? time;

  @override
  Widget build(BuildContext context) {
    final label = time == null
        ? 'Sending…'
        : MaterialLocalizations.of(context)
              .formatTimeOfDay(TimeOfDay.fromDateTime(time!.toLocal()));
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: .86,
        child: Align(
          alignment: own ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: own ? const Color(0xffe8ddff) : Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$name · $label',
                  style: const TextStyle(
                    color: violet,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                SelectableText(text, style: const TextStyle(color: ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
