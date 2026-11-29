#include "PathsProcessor.h"

#include <QDir>
#include <QFileInfo>
#include <QStringList>
#include <QVariantMap>

namespace {

QString normalizeDirPath(QString s)
{
    s.replace(QLatin1Char('\\'), QLatin1Char('/'));
    return s;
}

QString withUserSeparators(QString path, const QString &input)
{
    if (input.contains(QLatin1Char('\\')))
        path.replace(QLatin1Char('/'), QLatin1Char('\\'));
    return path;
}

QString commonPrefixOf(const QStringList &names, const QString &prefix)
{
    if (names.isEmpty())
        return prefix;

    QString common = names.first();
    for (int i = 1; i < names.size(); ++i)
    {
        while (!common.isEmpty() && !names.at(i).startsWith(common, Qt::CaseSensitive))
            common.chop(1);
        if (common.isEmpty())
            break;
    }
    return common.size() < prefix.size() ? prefix : common;
}

}

PathsProcessor::PathsProcessor(QObject *parent): QObject(parent) {}

void PathsProcessor::setShowHidden(bool show)
{
    if (show == m_showHidden) return;
    m_showHidden = show;
    emit showHiddenChanged();
}

PathsProcessor::InputParts PathsProcessor::splitInput(const QString &input)
{
    const QString norm = normalizeDirPath(input);
    const int slash = norm.lastIndexOf(QLatin1Char('/'));
    if (slash == -1)
        return { QString(), norm };
    return { norm.left(slash + 1), norm.mid(slash + 1) };
}

PathsProcessor::Lookup PathsProcessor::lookup(const QString &input) const
{
    Lookup l{ splitInput(input), {} };
    if (!l.parts.dir.isEmpty())
        l.found = listDir(l.parts.dir, QDir::Name, l.parts.prefix);
    return l;
}

QVector<File> PathsProcessor::listDir
(
    const QString &dirPath, 
    QDir::SortFlags sort,
    const QString &prefix
) const
{
    QVector<File> out;
    const QDir dir(dirPath);
    if (!dir.exists())
        return out;

    QDir::Filters filters = QDir::AllEntries | QDir::NoDotAndDotDot;
    if (m_showHidden)
        filters |= QDir::Hidden | QDir::System;

    const QFileInfoList infos = dir.entryInfoList(filters, sort);
    out.reserve(infos.size());
    for (const QFileInfo &fi : infos)
        if (prefix.isEmpty() || fi.fileName().startsWith(prefix, Qt::CaseSensitive))
            out.push_back(File::fromInfo(fi));
    return out;
}

std::optional<QVector<File>> PathsProcessor::getFilesByPath(const QString &path)
{
    const QDir dir(path);
    if (!dir.exists())
        return std::nullopt;

    return listDir(dir.absolutePath(), QDir::DirsFirst | QDir::Name);
}

QString PathsProcessor::parentOf(const QString &path) const
{
    const QString p = QDir::fromNativeSeparators(path.trimmed());
    if (p.isEmpty() || p.contains(QLatin1Char('#')) || !QDir::isAbsolutePath(p))
        return {};

    QDir dir(p);
    return dir.cdUp() ? dir.path() : QString();
}

QVariantList PathsProcessor::candidates() const
{
    QVariantList out;
    out.reserve(m_candidates.size());
    for (const File &e : m_candidates)
        out.append(QVariantMap
        {
            { QStringLiteral("name"),  e.name  },
            { QStringLiteral("isDir"), e.isDir },
            { QStringLiteral("path"),  e.path  }
        });
    return out;
}

void PathsProcessor::setCandidates(QVector<File> c)
{
    if (m_candidates.isEmpty() && c.isEmpty())
        return;
    m_candidates = std::move(c);
    emit candidatesChanged();
}

QVector<File> PathsProcessor::findCandidates(const QString &input) const
{
    return lookup(input).found;
}

QString PathsProcessor::completePrefix(const QString &input) const
{
    const auto [parts, found] = lookup(input);
    if (found.isEmpty())
        return input;

    QStringList names;
    names.reserve(found.size());
    for (const File &e : found)
        names << e.name;

    const QString common = commonPrefixOf(names, parts.prefix);
    if (common.size() <= parts.prefix.size())
        return input;

    QString result = parts.dir + common;
    if (found.size() == 1 && found.first().isDir)
        result += QLatin1Char('/');
    return withUserSeparators(result, input);
}
