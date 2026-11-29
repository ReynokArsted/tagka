#include "RequestProcessor.h"

#include <QCoreApplication>
#include <QtConcurrentRun>
#include <QUuid>
#include <utility>

#include "Storage.h"

RequestProcessor::RequestProcessor(QObject *parent)
    : QObject(parent)
    , m_files(new FileList(this))
    , m_paths(new PathsProcessor(this))
{

    connect(m_paths, &PathsProcessor::candidatesChanged, this, [this]
    {
        if (!m_paths->candidateEntries().isEmpty())
            m_files->setEntries(m_paths->candidateEntries());
    });
    connect(&m_watcher, &QFutureWatcher<Result>::finished, this, &RequestProcessor::finishSearch);
}

void RequestProcessor::setStorage(Storage *db)
{
    if (db == m_storage) return;
    m_storage = db;
    delete m_tags;
    m_tags = db ? new TagsProcessor(db, this) : nullptr;
    refreshPendingSearch();
    emit tagsChanged();
    emit storageChanged();
}

void RequestProcessor::doRequest(const QString &input)
{
    if (input.trimmed().isEmpty())
    {
        m_pending.reset();
        m_discardRunning = m_running.has_value();
        m_files->setEntries({});
        setSearching(false);
        return;
    }

    submit({input, false});
}

void RequestProcessor::updateCandidates(const QString &input)
{
    if (input.contains(QLatin1Char('/')) || input.contains(QLatin1Char('\\')))
        submit({input, true});
    else
        clearCandidates();
}

void RequestProcessor::clearCandidates()
{
    if (m_pending && m_pending->candidates)
        m_pending.reset();
    if (m_running && m_running->candidates)
        m_discardRunning = true;
    m_paths->setCandidates({});
    setSearching(m_pending.has_value() || (m_running.has_value() && !m_discardRunning));
}

void RequestProcessor::refreshPendingSearch()
{
    if (!m_pending && m_running && !m_discardRunning)
        submit(*m_running);
}

void RequestProcessor::submit(Request request)
{
    m_pending = std::move(request);
    m_discardRunning = m_running.has_value();
    startPending();
    setSearching(true);
}

void RequestProcessor::startPending()
{
    if (m_running || !m_pending)
        return;

    m_running = std::exchange(m_pending, std::nullopt);
    m_discardRunning = false;
    const bool showHidden = m_paths->showHidden();
    const bool hasStorage = m_storage != nullptr;
    m_watcher.setFuture(QtConcurrent::run([request = *m_running, showHidden, hasStorage]
    {
        Result result;
        if (!request.candidates && request.input.contains(QLatin1Char('#')))
        {
            if (!hasStorage)
                return result;

            Storage database(QUuid::createUuid().toString());
            if (!database.openReadOnly())
            {
                result.error = QCoreApplication::translate("TagsProcessor", "Ошибка чтения базы данных");
                result.critical = true;
                return result;
            }
            TagsProcessor tags(&database);
            connect(&tags, &TagsProcessor::errorOccurred, &tags,
                [&result](const QString &message, bool critical)
                {
                    result.error = message;
                    result.critical = critical;
                });
            result.entries = tags.getFilesByTags(request.input);
        }
        else
        {
            PathsProcessor paths;
            paths.setShowHidden(showHidden);
            if (request.candidates)
                result.entries = paths.findCandidates(request.input);
            else
            {
                result.entries = paths.getFilesByPath(request.input);
                if (!result.entries)
                {
                    auto matches = paths.findCandidates(request.input);
                    if (!matches.isEmpty())
                        result.entries = std::move(matches);
                }
            }
        }
        return result;
    }));
}

void RequestProcessor::finishSearch()
{
    const bool apply = !m_discardRunning;
    const bool candidates = m_running->candidates;
    m_running.reset();

    if (apply)
    {
        Result result = m_watcher.result();
        if (result.entries)
        {
            if (candidates)
                m_paths->setCandidates(std::move(*result.entries));
            else
                m_files->setEntries(*result.entries);
        }
        if (!result.error.isEmpty())
            emit errorOccurred(result.error, result.critical);
    }

    startPending();
    setSearching(m_running.has_value());
}

void RequestProcessor::setSearching(bool searching)
{
    if (m_searching == searching)
        return;
    m_searching = searching;
    emit searchingChanged();
}
