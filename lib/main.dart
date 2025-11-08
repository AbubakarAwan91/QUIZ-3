import 'package:flutter/material.dart';

void main() {
  runApp(const FlashcardsApp());
}

class Flashcard {
  final String id;
  final String question;
  final String answer;
  Flashcard({required this.id, required this.question, required this.answer});
}

class FlashcardsApp extends StatelessWidget {
  const FlashcardsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mini Flashcards',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const FlashcardsHome(),
    );
  }
}

class FlashcardsHome extends StatefulWidget {
  const FlashcardsHome({super.key});

  @override
  State<FlashcardsHome> createState() => _FlashcardsHomeState();
}

class _FlashcardsHomeState extends State<FlashcardsHome> {
  final GlobalKey<SliverAnimatedListState> _listKey = GlobalKey<SliverAnimatedListState>();
  final ScrollController _scrollController = ScrollController();

  List<Flashcard> _cards = [];
  int _learnedCount = 0;
  Set<String> _revealedIds = {}; // which cards are showing the answer

  @override
  void initState() {
    super.initState();
    _loadInitialSet();
  }

  void _loadInitialSet() {
    // create a default set of cards
    final initial = List.generate(
      8,
          (i) => Flashcard(
        id: UniqueKey().toString(),
        question: 'Question ${i + 1}',
        answer: 'Answer for question ${i + 1}',
      ),
    );

    // If there are currently items in SliverAnimatedList, remove them first (for refresh)
    // We'll just reset the data and rebuild by rebuilding the widget
    setState(() {
      _cards = initial;
      _learnedCount = 0;
      _revealedIds.clear();
    });
  }

  Future<void> _refreshQuiz() async {
    // simulate network or quiz regeneration delay
    await Future.delayed(const Duration(milliseconds: 300));
    // create a new random-ish set (here just re-labeled)
    final newSet = List.generate(
      10,
          (i) => Flashcard(
        id: UniqueKey().toString(),
        question: 'New Q ${i + 1}',
        answer: 'New A ${i + 1}',
      ),
    );

    setState(() {
      _cards = newSet;
      _learnedCount = 0;
      _revealedIds.clear();
    });
  }

  void _addCard(String question, String answer) {
    final card = Flashcard(id: UniqueKey().toString(), question: question, answer: answer);
    setState(() {
      _cards.insert(0, card);
    });
    // animate insertion in SliverAnimatedList if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = _listKey.currentState;
      if (state != null) state.insertItem(0, duration: const Duration(milliseconds: 300));
      // ensure user can see the inserted card
      _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  void _markLearned(int index) {
    setState(() {
      _learnedCount += 1;
      _cards.removeAt(index);
    });
  }

  Widget _buildCard(BuildContext context, int index, Animation<double> animation) {
    final card = _cards[index];

    return SizeTransition(
      sizeFactor: animation,
      axisAlignment: 0.0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
        child: Dismissible(
          key: ValueKey(card.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20.0),
            decoration: BoxDecoration(
              color: Colors.green.shade600,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: const Icon(Icons.check, color: Colors.white),
          ),
          onDismissed: (_) {
            // On swipe, mark as learned and remove with animation
            final removedIndex = index;
            final removedCard = _cards[removedIndex];
            // remove with SliverAnimatedList removeItem animation
            final state = _listKey.currentState;
            if (state != null) {
              state.removeItem(
                removedIndex,
                    (context, animation) => _buildRemovedCard(removedCard, animation),
                duration: const Duration(milliseconds: 350),
              );
            }
            // after the animated removal, update model and learned count
            // But we already triggered removeItem which will call builder. To keep logic simple,
            // we increment learned count here and remove from list state.
            setState(() {
              _learnedCount += 1;
              _cards.removeAt(removedIndex);
              _revealedIds.remove(removedCard.id);
            });
          },
          child: Material(
            elevation: 1,
            borderRadius: BorderRadius.circular(12.0),
            child: InkWell(
              onTap: () {
                setState(() {
                  if (_revealedIds.contains(card.id)) {
                    _revealedIds.remove(card.id);
                  } else {
                    _revealedIds.add(card.id);
                  }
                });
              },
              borderRadius: BorderRadius.circular(12.0),
              child: Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(card.question, style: Theme.of(context).textTheme.titleMedium),
                        ),
                        const SizedBox(width: 8),
                        Icon(_revealedIds.contains(card.id) ? Icons.expand_less : Icons.expand_more),
                      ],
                    ),
                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: Padding(
                        padding: const EdgeInsets.only(top: 12.0),
                        child: Text(card.answer, style: Theme.of(context).textTheme.bodyMedium),
                      ),
                      crossFadeState: _revealedIds.contains(card.id) ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 250),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRemovedCard(Flashcard card, Animation<double> animation) {
    return SizeTransition(
      sizeFactor: animation,
      axisAlignment: 0.0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
        child: Material(
          elevation: 0,
          borderRadius: BorderRadius.circular(12.0),
          child: Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Row(
              children: [
                Expanded(child: Text(card.question)),
                const SizedBox(width: 8),
                const Icon(Icons.check, color: Colors.green),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAddDialog() async {
    final qController = TextEditingController();
    final aController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add new flashcard'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qController,
              decoration: const InputDecoration(labelText: 'Question'),
            ),
            TextField(
              controller: aController,
              decoration: const InputDecoration(labelText: 'Answer'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (qController.text.trim().isNotEmpty) {
                Navigator.of(context).pop(true);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (result == true) {
      _addCard(qController.text.trim(), aController.text.trim());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSeen = _cards.length + _learnedCount; // total in this session

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshQuiz,
          edgeOffset: 6.0,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 120,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsetsDirectional.only(start: 16, bottom: 16),
                  title: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Flashcards'),
                      SizedBox(
                        height: 18,
                        child: Text('${_learnedCount} of ${totalSeen} learned', style: Theme.of(context).textTheme.bodySmall),
                      )
                    ],
                  ),
                ),
                backgroundColor: Theme.of(context).colorScheme.primary,
              ),

              // If there are no cards show a friendly message
              if (_cards.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.school, size: 72, color: Colors.black26),
                        const SizedBox(height: 12),
                        Text('No cards — pull to refresh or tap + to add', style: Theme.of(context).textTheme.bodyMedium),
                        const SizedBox(height: 8),
                        Text('Learned: $_learnedCount', style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                )
              else
                SliverAnimatedList(
                  key: _listKey,
                  initialItemCount: _cards.length,
                  itemBuilder: (context, index, animation) => _buildCard(context, index, animation),
                ),

              // Add extra padding at the bottom so FAB doesn't cover content
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 80),
              )
            ],
          ),
        ),
      ),
    );
  }
}
