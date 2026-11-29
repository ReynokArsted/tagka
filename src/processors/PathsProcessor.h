#pragma once

#include <QDir>
#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVector>
#include <optional>
#include <QtQml/qqmlregistration.h>

#include "File.h"

class PathsProcessor : public QObject
{
    Q_OBJECT
    QML_ANONYMOUS
    Q_PROPERTY(QVariantList candidates READ candidates NOTIFY candidatesChanged)
    Q_PROPERTY(bool showHidden READ showHidden WRITE setShowHidden NOTIFY showHiddenChanged)

public:
    explicit PathsProcessor(QObject *parent = nullptr);

    std::optional<QVector<File>> getFilesByPath(const QString &path);

    bool showHidden() const { return m_showHidden; }
    void setShowHidden(bool show);

    Q_INVOKABLE QString parentOf(const QString &path) const;

    QVariantList candidates() const;
    const QVector<File> &candidateEntries() const { return m_candidates; }

    QVector<File> findCandidates(const QString &input) const;
    void setCandidates(QVector<File> candidates);
    Q_INVOKABLE QString completePrefix(const QString &input) const;

signals:
    void candidatesChanged();
    void showHiddenChanged();

private:
    struct InputParts
    {
        QString dir;
        QString prefix;
    };
    struct Lookup
    {
        InputParts parts;
        QVector<File> found;
    };

    static InputParts splitInput(const QString &input);
    Lookup lookup(const QString &input) const;
    QVector<File> listDir
    (
        const QString &dirPath,
        QDir::SortFlags sort,
        const QString &prefix = QString()
    ) const;

    bool m_showHidden = false;
    QVector<File> m_candidates;
};
